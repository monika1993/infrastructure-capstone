# -----------------------------------------------------------------------------
# main.tf (module: cloudfront)
#
# Puts AWS's worldwide network in front of the load balancer:
#
#   user ──HTTPS──► CloudFront (*.cloudfront.net, free certificate)
#                     │  WAF checks the request first (edge firewall)
#                     │  adds security headers to every answer
#                     ▼
#                   load balancer (HTTP, port 80) + secret header X-Origin-Verify
#
#   - http:// is redirected to https://
#   - nothing is cached (this is an app, every page may be different);
#     CloudFront is used for HTTPS, the firewall and the security headers
#   - the secret header lets the load balancer refuse anyone who did not
#     come through THIS distribution (checked in Step 8 Part B)
# -----------------------------------------------------------------------------

# The secret header value: 32 random letters/numbers, created once and kept
# in the Terraform state (never in code).
resource "random_password" "origin_verify" {
  length  = 32
  special = false
}

# AWS's ready-made policies (looked up by name).
data "aws_cloudfront_cache_policy" "disabled" {
  name = "Managed-CachingDisabled"
}

data "aws_cloudfront_origin_request_policy" "all_viewer_except_host" {
  name = "Managed-AllViewerExceptHostHeader" # pass everything, but Host = the load balancer
}

data "aws_cloudfront_response_headers_policy" "security" {
  name = "Managed-SecurityHeadersPolicy" # HSTS, X-Frame-Options, X-Content-Type-Options...
}

resource "aws_cloudfront_distribution" "this" {
  # checkov:skip=CKV2_AWS_42:Practice project, no own domain; the free *.cloudfront.net certificate gives viewers HTTPS
  # checkov:skip=CKV_AWS_174:The free *.cloudfront.net certificate cannot set a minimum TLS version (no own domain)
  # checkov:skip=CKV2_AWS_47:False alarm: the Log4j rules (KnownBadInputs) come from waf_managed_rule_groups in tfvars
  # checkov:skip=CKV_AWS_86:Access logs not needed for this learning project; WAF metrics and ALB logs are kept
  # checkov:skip=CKV_AWS_305:Origin is an app behind the ALB, not an S3 website; the app serves /
  # checkov:skip=CKV_AWS_310:Only one origin (one region); a failover origin would need a second stack
  # checkov:skip=CKV_AWS_374:The shop is open to all countries; price_class already limits edge locations
  enabled         = true
  is_ipv6_enabled = true
  comment         = "${var.name_prefix} - app behind the load balancer"
  price_class     = var.price_class
  web_acl_id      = var.web_acl_arn

  origin {
    origin_id   = "alb"
    domain_name = var.origin_domain_name

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only" # the load balancer has no certificate (no domain)
      origin_ssl_protocols   = ["TLSv1.2"]
    }

    custom_header {
      name  = var.origin_verify_header_name
      value = random_password.origin_verify.result
    }
  }

  default_cache_behavior {
    target_origin_id       = "alb"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    cache_policy_id            = data.aws_cloudfront_cache_policy.disabled.id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.all_viewer_except_host.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security.id
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # The free *.cloudfront.net certificate (no domain of our own).
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = merge(var.tags, { Name = var.name_prefix })
}