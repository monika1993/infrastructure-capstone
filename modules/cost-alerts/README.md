# Module: cost-alerts

One monthly AWS **budget** (whole account) that emails `email_addresses` when
actual spend passes `actual_alert_percents` of `monthly_limit_usd`, and when the
month's forecast passes `forecast_alert_percent`. It only warns - it never
stops anything.

Used by: `projects/03-ecs-fargate` (Step 10).