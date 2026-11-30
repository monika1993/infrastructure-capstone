# -----------------------------------------------------------------------------
# main.tf (module: argocd)
#
# GitOps: Argo CD runs INSIDE the cluster and keeps it the same as a folder in
# Git. Change a file in Git -> Argo CD changes the cluster. Change the cluster
# by hand -> Argo CD changes it back.
#
#   Deploy key (read) ... read-only SSH key for the private gitops-apps repo,
#                         read from SSM Parameter Store (never stored in Git)
#   Argo CD (Helm) ...... the GitOps engine; knows the repo and its key
#   Clean-up step ....... at DESTROY time only: deletes the apps first, so
#                         the load balancers they created are removed while
#                         Argo CD and the load balancer controller still run
#   Root application .... "deploy everything under <apps_path> and keep it
#                         in sync" (Helm chart argocd-apps)
#
# Order when building:   Argo CD -> root application -> clean-up step (no-op)
# Order when destroying: clean-up step -> root application -> Argo CD
# The ROOT makes this whole module wait for the network (module.vpc), so the
# NAT gateway is still there while the clean-up step runs.
# -----------------------------------------------------------------------------

# The private half of the repo's read-only deploy key (SecureString).
data "aws_ssm_parameter" "deploy_key" {
  name            = var.repo_ssh_key_parameter
  with_decryption = true
}

resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version
  namespace        = var.namespace
  create_namespace = true

  wait        = true
  atomic      = true
  timeout     = 900
  max_history = 5

  values = [
    # Normal settings (shown in the plan).
    yamlencode({
      dex           = { enabled = false } # no single sign-on in this course
      notifications = { enabled = false } # no Slack/e-mail messages
      configs = {
        repositories = {
          (var.repo_name) = {
            name = var.repo_name
            type = "git"
            url  = var.repo_url
          }
        }
      }
    }),
    # The deploy key, kept separate so the plan shows it as (sensitive value).
    # Helm merges both blocks into one repository entry.
    yamlencode({
      configs = {
        repositories = {
          (var.repo_name) = {
            sshPrivateKey = data.aws_ssm_parameter.deploy_key.value
          }
        }
      }
    }),
  ]
}

# -----------------------------------------------------------------------------
# Clean-up step (runs ONLY during destroy).
# Problem it solves: apps create AWS load balancers that Terraform does not
# know about. If Argo CD or the load balancer controller were removed first,
# those load balancers would be left behind and the VPC could not be deleted.
# So before Argo CD is uninstalled we:
#   1. delete all Argo CD Applications - Argo CD then deletes everything they
#      created (the "resources finalizer")
#   2. delete any Ingress left in the cluster - the load balancer controller
#      then deletes its ALB
# Needs the AWS CLI and kubectl (both are on GitHub's runners).
# -----------------------------------------------------------------------------
resource "terraform_data" "cleanup_on_destroy" {
  input = {
    cluster_name = var.cluster_name
    region       = var.region
    namespace    = var.namespace
  }

  provisioner "local-exec" {
    when        = destroy
    interpreter = ["/bin/bash", "-c"]
    environment = {
      CLUSTER   = self.input.cluster_name
      REGION    = self.input.region
      NAMESPACE = self.input.namespace
    }
    command = <<-EOT
      KC=$(mktemp)
      if ! aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER" --kubeconfig "$KC"; then
        echo "Cluster not reachable - nothing to clean up."
        exit 0
      fi
      export KUBECONFIG="$KC"
      echo "1/2 Deleting Argo CD applications and everything they created..."
      kubectl delete applications.argoproj.io --all -n "$NAMESPACE" --wait=true --timeout=10m || true
      echo "2/2 Deleting any remaining Ingresses (their load balancers)..."
      kubectl delete ingress --all --all-namespaces --wait=true --timeout=10m || true
      echo "Giving the load balancer controller 30 seconds to finish..."
      sleep 30
    EOT
  }

  depends_on = [helm_release.root_app]
}

# -----------------------------------------------------------------------------
# The root application: "deploy everything under <apps_path>, keep it in sync".
#   automated.prune    = delete things that were removed from Git
#   automated.selfHeal = undo changes made by hand in the cluster
#   finalizer          = when this app is deleted, delete what it created too
# -----------------------------------------------------------------------------
resource "helm_release" "root_app" {
  name        = "argocd-root-app"
  repository  = "https://argoproj.github.io/argo-helm"
  chart       = "argocd-apps"
  version     = var.argocd_apps_chart_version
  namespace   = var.namespace
  wait        = true
  timeout     = 300
  max_history = 5

  values = [yamlencode({
    applications = {
      apps = {
        namespace  = var.namespace
        project    = "default"
        finalizers = ["resources-finalizer.argocd.argoproj.io"]
        source = {
          repoURL        = var.repo_url
          targetRevision = var.target_revision
          path           = var.apps_path
          directory      = { recurse = true }
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "default"
        }
        syncPolicy = {
          automated   = { prune = true, selfHeal = true }
          syncOptions = ["CreateNamespace=true"]
        }
      }
    }
  })]

  depends_on = [helm_release.argocd]
}