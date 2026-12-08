# -----------------------------------------------------------------------------
# main.tf (module: security-baseline)
#
# Two account-wide security guards:
#
#   CloudTrail ... a record of WHO did WHAT, WHEN, from WHERE - every AWS API
#                  call in every region (console clicks, CLI, Terraform...)
#                  -> log files in S3, with a fingerprint check so nobody can
#                  quietly change them
#
#   GuardDuty .... AWS's threat detector. It reads CloudTrail, VPC flow logs
#                  and DNS logs by itself and raises "findings" (e.g. a server
#                  talking to a known bad address, unusual API calls)
#                  -> EventBridge rule -> alerts topic -> email
#
#   finding ──► EventBridge (severity >= N) ──► SNS alerts topic ──► email
# -----------------------------------------------------------------------------

# -----------------------------------------------------------------------------
# CloudTrail
# -----------------------------------------------------------------------------
resource "aws_cloudtrail" "this" {
  # checkov:skip=CKV2_AWS_10:Sending the trail to CloudWatch Logs costs money; it is kept in S3
  # checkov:skip=CKV_AWS_252:A message per log file would only be noise; GuardDuty alerts go to SNS
  # checkov:skip=CKV_AWS_35:Trail files are encrypted by the bucket encryption
  name           = "${var.name_prefix}-trail"
  s3_bucket_name = var.cloudtrail_bucket_name

  is_multi_region_trail         = true # record every region, not just London
  include_global_service_events = true # IAM, CloudFront, ... (global services)
  enable_log_file_validation    = true # fingerprint files, so changes are detectable

  tags = var.tags
}

# -----------------------------------------------------------------------------
# GuardDuty
# -----------------------------------------------------------------------------
resource "aws_guardduty_detector" "this" {
  # checkov:skip=CKV2_AWS_3:One account and one region; no AWS Organizations setup
  enable                       = true
  finding_publishing_frequency = var.guardduty_publishing_frequency
  tags                         = var.tags
}

# EventBridge: catch GuardDuty findings at or above the chosen severity ...
resource "aws_cloudwatch_event_rule" "guardduty_findings" {
  name        = "${var.name_prefix}-guardduty-findings"
  description = "GuardDuty findings with severity >= ${var.findings_min_severity} -> alerts topic"

  event_pattern = jsonencode({
    source      = ["aws.guardduty"]
    detail-type = ["GuardDuty Finding"]
    detail = {
      severity = [{ numeric = [">=", var.findings_min_severity] }]
    }
  })

  tags = var.tags
}

# ... and send a short, readable line to the alerts topic (email).
resource "aws_cloudwatch_event_target" "guardduty_to_alerts" {
  rule      = aws_cloudwatch_event_rule.guardduty_findings.name
  target_id = "alerts-topic"
  arn       = var.findings_topic_arn

  input_transformer {
    input_paths = {
      title    = "$.detail.title"
      severity = "$.detail.severity"
      type     = "$.detail.type"
      region   = "$.region"
      account  = "$.account"
    }
    input_template = "\"GuardDuty finding - severity <severity> - <title> - type <type> - account <account> - region <region>\""
  }
}