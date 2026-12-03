# -----------------------------------------------------------------------------
# variables.tf (module: waf)
# The questions this module asks. One call = one web firewall (WAF web ACL).
# Two ways to use it:
#   edge firewall (CloudFront) - allow by default, block known attacks and
#                                floods (managed rules + rate limit)
#   door check (load balancer) - block by default, allow ONLY requests that
#                                carry CloudFront's secret header
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in every name, e.g. 'retailco-ecs-dev-edge'."
  type        = string
}

variable "scope" {
  description = "CLOUDFRONT (must be created in us-east-1) or REGIONAL (load balancer, same region)."
  type        = string

  validation {
    condition     = contains(["CLOUDFRONT", "REGIONAL"], var.scope)
    error_message = "scope must be CLOUDFRONT or REGIONAL."
  }
}

variable "managed_rule_groups" {
  description = "AWS-managed rule sets to switch on, e.g. [\"AWSManagedRulesCommonRuleSet\"]. Each costs about $1/month."
  type        = list(string)
  default     = []
}

variable "rate_limit_per_5min" {
  description = "Block an IP address that sends more than this many requests in 5 minutes. 0 = no limit."
  type        = number
  default     = 0
}

variable "required_header_name" {
  description = "Door-check mode: only allow requests with this header (e.g. 'X-Origin-Verify'). null = edge mode (allow by default)."
  type        = string
  default     = null
}

variable "required_header_value" {
  description = "Secret value the header must have (from the cloudfront module)."
  type        = string
  default     = null
  sensitive   = true
}

variable "associate_resource_arns" {
  description = "REGIONAL only: resources to protect, e.g. [load balancer ARN]. CloudFront is linked from the distribution instead."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}