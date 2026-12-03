# -----------------------------------------------------------------------------
# variables.tf (module: cloudfront)
# The questions this module asks. One call = one CloudFront distribution in
# front of one load balancer.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in names and the description, e.g. 'retailco-ecs-dev'."
  type        = string
}

variable "origin_domain_name" {
  description = "Where CloudFront fetches the pages from: the load balancer's DNS name (from the alb module)."
  type        = string
}

variable "origin_verify_header_name" {
  description = "Name of the secret header CloudFront adds to every request to the load balancer."
  type        = string
  default     = "X-Origin-Verify"
}

variable "web_acl_arn" {
  description = "Web firewall (WAF, scope CLOUDFRONT, created in us-east-1) to put in front. null = none."
  type        = string
  default     = null
}

variable "price_class" {
  description = "Which CloudFront locations to use: PriceClass_100 (Europe + North America, cheapest), PriceClass_200, PriceClass_All."
  type        = string
  default     = "PriceClass_100"
}

variable "tags" {
  description = "Extra tags added to every resource in this module."
  type        = map(string)
  default     = {}
}