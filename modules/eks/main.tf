# -----------------------------------------------------------------------------
# main.tf (module: eks)
#
# Builds ONE Kubernetes cluster (Amazon EKS) and ONE group of worker servers:
#
#   Cluster role ........ the control plane's ID badge (AWS runs the control
#                         plane for us; this badge lets it manage network cards)
#   Log group ........... where the control plane's logs go (encrypted)
#   EKS cluster ......... the "brain" of Kubernetes, run by AWS ($0.10/hour)
#   OIDC provider ....... trust link so single apps can get their own AWS
#                         permissions (used by the irsa module, Step 6)
#   Node role ........... the worker servers' ID badge
#   Launch template ..... recipe for each worker: IMDSv2, encrypted gp3 disk
#   Node group .......... the worker servers (EC2) where containers run;
#                         AWS creates, updates and replaces them for us
#   Access entries ...... who may use kubectl on this cluster, and how much
# -----------------------------------------------------------------------------

# =============================================================================
# 1. The control plane
# =============================================================================

# "Who may wear the cluster badge?" -> only the EKS service.
data "aws_iam_policy_document" "cluster_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cluster" {
  name               = "${var.cluster_name}-cluster-role"
  assume_role_policy = data.aws_iam_policy_document.cluster_assume.json
  tags               = var.tags
}

# AWS's ready-made permission set for an EKS control plane.
resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# Let the control plane use OUR key to lock/unlock Kubernetes secrets.
# (The key policy's Rule 1 "the account is in charge" allows IAM to grant this.)
data "aws_iam_policy_document" "cluster_kms" {
  count = var.enable_secrets_encryption ? 1 : 0

  statement {
    actions   = ["kms:Encrypt", "kms:Decrypt", "kms:ListGrants", "kms:DescribeKey"]
    resources = [var.kms_key_arn]
  }
}

resource "aws_iam_role_policy" "cluster_kms" {
  count = var.enable_secrets_encryption ? 1 : 0

  name   = "use-secrets-kms-key"
  role   = aws_iam_role.cluster.id
  policy = data.aws_iam_policy_document.cluster_kms[0].json
}

# Create the log group OURSELVES before the cluster - otherwise EKS creates it
# with "keep forever" and no encryption. The name is fixed by AWS.
resource "aws_cloudwatch_log_group" "cluster" {
  # checkov:skip=CKV_AWS_338:Short retention on purpose (cost)
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn
  tags              = var.tags
}

resource "aws_eks_cluster" "this" {
  # checkov:skip=CKV_AWS_37:Only the control plane log types we need are on (cost)
  # checkov:skip=CKV_AWS_38:Laptop kubectl and GitHub runners need the public endpoint; login is IAM-only
  # checkov:skip=CKV_AWS_39:Laptop kubectl and GitHub runners need the public endpoint; login is IAM-only
  # checkov:skip=CKV_AWS_58:False alarm: secrets ARE encrypted with our KMS key (dynamic encryption_config, enable_secrets_encryption = true)
  name     = var.cluster_name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.cluster.arn

  # Network: the control plane puts its network cards in our private subnets.
  # Private access = nodes talk to it inside the VPC.
  # Public access  = your laptop and GitHub's runners can reach it.
  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.public_access_cidrs
  }

  # Who may log in: ONLY through access entries (section 3 below).
  # We do not give the creator automatic admin - every admin is listed
  # explicitly, so the list is visible and reviewable in code.
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  # Lock Kubernetes secrets with our own key ("envelope encryption").
  dynamic "encryption_config" {
    for_each = var.enable_secrets_encryption ? [1] : []
    content {
      resources = ["secrets"]
      provider {
        key_arn = var.kms_key_arn
      }
    }
  }

  enabled_cluster_log_types = var.enabled_log_types

  # STANDARD = when this version's standard support ends, AWS upgrades the
  # cluster instead of silently charging 6x for extended support.
  upgrade_policy {
    support_type = "STANDARD"
  }

  tags = merge(var.tags, { Name = var.cluster_name })

  # The badge permissions and the log group must exist first.
  depends_on = [
    aws_iam_role_policy_attachment.cluster,
    aws_iam_role_policy.cluster_kms,
    aws_cloudwatch_log_group.cluster,
  ]
}

# Trust link for IRSA: "AWS, trust tokens signed by THIS cluster".
resource "aws_iam_openid_connect_provider" "this" {
  count = var.enable_irsa ? 1 : 0

  url            = aws_eks_cluster.this.identity[0].oidc[0].issuer
  client_id_list = ["sts.amazonaws.com"]
  tags           = merge(var.tags, { Name = "${var.cluster_name}-irsa" })
}

# =============================================================================
# 2. The worker servers (managed node group)
# =============================================================================

data "aws_iam_policy_document" "node_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "node" {
  name               = "${var.cluster_name}-node-role"
  assume_role_policy = data.aws_iam_policy_document.node_assume.json
  tags               = var.tags
}

# AWS's ready-made permission sets every EKS node needs.
locals {
  node_policies = {
    worker = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"          # join the cluster
    cni    = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"               # give pods IP addresses
    ecr    = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly" # download images from ECR
    ssm    = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"       # Session Manager, no SSH
  }
}

resource "aws_iam_role_policy_attachment" "node" {
  for_each = local.node_policies

  role       = aws_iam_role.node.name
  policy_arn = each.value
}

# Recipe for each worker. No image is set: EKS picks the right one for the
# Kubernetes version (node_ami_type).
resource "aws_launch_template" "node" {
  name                   = "${var.cluster_name}-node"
  description            = "Recipe for ${var.cluster_name} worker nodes"
  update_default_version = true

  # IMDSv2 only, and hop limit 1: containers on the node can NOT borrow the
  # node's badge. Apps get their own small badge through IRSA instead.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # Disk: gp3, encrypted with AWS's EBS key (our own key would need extra
  # rules for the Auto Scaling service - not worth it here).
  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_size           = var.node_disk_size_gb
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "${var.cluster_name}-node" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = merge(var.tags, { Name = "${var.cluster_name}-node" })
  }

  tags = var.tags
}

resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.cluster_name}-default"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.subnet_ids

  ami_type       = var.node_ami_type
  capacity_type  = var.node_capacity_type
  instance_types = var.node_instance_types
  labels         = var.node_labels

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  # During updates, replace one node at a time.
  update_config {
    max_unavailable = 1
  }

  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }

  tags = var.tags

  depends_on = [aws_iam_role_policy_attachment.node]
}

# =============================================================================
# 3. Who may use the cluster (access entries)
# An access entry = "this IAM user/role may log in to the cluster".
# The policy association = "and this is what they may do".
# =============================================================================

resource "aws_eks_access_entry" "admin" {
  for_each = toset(var.admin_principal_arns)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value
  type          = "STANDARD"
  tags          = var.tags
}

resource "aws_eks_access_policy_association" "admin" {
  for_each = toset(var.admin_principal_arns)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.admin[each.key].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }
}

resource "aws_eks_access_entry" "viewer" {
  for_each = toset(var.viewer_principal_arns)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value
  type          = "STANDARD"
  tags          = var.tags
}

resource "aws_eks_access_policy_association" "viewer" {
  for_each = toset(var.viewer_principal_arns)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.viewer[each.key].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSAdminViewPolicy"

  access_scope {
    type = "cluster"
  }
}