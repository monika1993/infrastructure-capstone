# -----------------------------------------------------------------------------
# main.tf (module: waf)
#
# A web firewall that looks at every HTTP request BEFORE it reaches the app.
#
#   Edge mode (CloudFront, scope CLOUDFRONT, us-east-1):
#     rule 1  rate limit ............ one IP sends too many requests -> block
#     rule 10+ AWS managed rules .... known attacks (SQL injection, XSS,
#                                     Log4j, bad IP addresses) -> block
#     anything else ................. allow
#
#   Door-check mode (load balancer, scope REGIONAL):
#     rule 100 secret header ........ request came through OUR CloudFront -> allow
#     anything else ................. block (403)
#
# Every rule reports to CloudWatch metrics and keeps sample requests, so you
# can see what was blocked in the console.
# -----------------------------------------------------------------------------

locals {
  door_check = var.required_header_name != null
}

resource "aws_wafv2_web_acl" "this" {
  # checkov:skip=CKV2_AWS_31:WAF logging costs money; CloudWatch metrics and sampled requests are on
  # checkov:skip=CKV_AWS_192:Edge WAF has the Log4j rules; the door-check WAF only allows the CloudFront header
  name        = var.name_prefix
  description = local.door_check ? "Only requests through our CloudFront" : "Edge protection: managed rules + rate limit"
  scope       = var.scope

  # What happens to a request that no rule decided on.
  default_action {
    dynamic "allow" {
      for_each = local.door_check ? [] : [1]
      content {}
    }
    dynamic "block" {
      for_each = local.door_check ? [1] : []
      content {}
    }
  }

  # Rule 1: rate limit per IP address.
  dynamic "rule" {
    for_each = var.rate_limit_per_5min > 0 ? [1] : []
    content {
      name     = "rate-limit-per-ip"
      priority = 1

      action {
        block {}
      }

      statement {
        rate_based_statement {
          limit              = var.rate_limit_per_5min
          aggregate_key_type = "IP"
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.name_prefix}-rate-limit"
        sampled_requests_enabled   = true
      }
    }
  }

  # Rules 10, 11, ...: AWS managed rule sets (kept up to date by AWS).
  dynamic "rule" {
    for_each = { for i, name in var.managed_rule_groups : name => i }
    content {
      name     = rule.key
      priority = 10 + rule.value

      # "none" = use the rule set's own block/allow decisions.
      override_action {
        none {}
      }

      statement {
        managed_rule_group_statement {
          vendor_name = "AWS"
          name        = rule.key
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.name_prefix}-${rule.key}"
        sampled_requests_enabled   = true
      }
    }
  }

  # Rule 100: door check - allow only requests with the secret header.
  dynamic "rule" {
    for_each = local.door_check ? [1] : []
    content {
      name     = "allow-our-cloudfront-only"
      priority = 100

      action {
        allow {}
      }

      statement {
        byte_match_statement {
          search_string         = var.required_header_value
          positional_constraint = "EXACTLY"

          field_to_match {
            single_header {
              name = lower(var.required_header_name) # WAF wants lower-case header names
            }
          }

          text_transformation {
            priority = 0
            type     = "NONE"
          }
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = "${var.name_prefix}-door-check"
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = var.name_prefix
    sampled_requests_enabled   = true
  }

  tags = var.tags
}

# REGIONAL only: put the firewall in front of the given resources.
# "count" (not for_each) so it also works when the load balancer is being
# built in the same apply and its ARN is not known yet.
resource "aws_wafv2_web_acl_association" "this" {
  count = var.scope == "REGIONAL" ? length(var.associate_resource_arns) : 0

  resource_arn = var.associate_resource_arns[count.index]
  web_acl_arn  = aws_wafv2_web_acl.this.arn
}