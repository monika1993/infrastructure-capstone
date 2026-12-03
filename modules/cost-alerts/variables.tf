# -----------------------------------------------------------------------------
# variables.tf (module: cost-alerts)
# The questions this module asks. One call = one monthly budget with emails.
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix used in the budget name, e.g. 'retailco-ecs-dev'."
  type        = string
}

variable "monthly_limit_usd" {
  description = "Monthly spending limit in US dollars, e.g. 30."
  type        = number
}

variable "email_addresses" {
  description = "Who gets the budget emails (no confirmation click needed)."
  type        = list(string)
}

variable "actual_alert_percents" {
  description = "Email when ACTUAL spend this month passes these percentages of the limit."
  type        = list(number)
  default     = [50, 80, 100]
}

variable "forecast_alert_percent" {
  description = "Email when the FORECAST for the month passes this percentage of the limit (early warning). 0 = off."
  type        = number
  default     = 100
}

variable "tags" {
  description = "Extra tags added to the budget."
  type        = map(string)
  default     = {}
}