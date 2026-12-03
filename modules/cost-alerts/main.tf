# -----------------------------------------------------------------------------
# main.tf (module: cost-alerts)
#
# A monthly AWS budget that emails you BEFORE the bill surprises you:
#
#   actual spend passes 50% / 80% / 100% of the limit ......... email
#   forecast says the month will end above the limit .......... email (early)
#
# The budget only WATCHES and warns - it never stops or deletes anything.
# It covers the whole AWS account (everything you run, not just this app).
# -----------------------------------------------------------------------------

resource "aws_budgets_budget" "monthly" {
  name         = "${var.name_prefix}-monthly"
  budget_type  = "COST"
  limit_amount = format("%.2f", var.monthly_limit_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  # One email rule per "actual spend" percentage.
  dynamic "notification" {
    for_each = toset(var.actual_alert_percents)
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.email_addresses
    }
  }

  # Early warning: the month is heading over the limit.
  dynamic "notification" {
    for_each = var.forecast_alert_percent > 0 ? [var.forecast_alert_percent] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "FORECASTED"
      subscriber_email_addresses = var.email_addresses
    }
  }

  tags = var.tags
}