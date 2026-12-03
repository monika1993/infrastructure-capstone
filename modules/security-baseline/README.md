# Module: security-baseline

Account-wide security guards (create once per AWS account and region):

- **CloudTrail** - multi-region trail, global service events, log file
  validation, into an S3 bucket (use the `s3` module with
  `allow_cloudtrail_delivery = true`).
- **GuardDuty** - threat detection, findings at or above
  `findings_min_severity` sent by EventBridge to the alerts topic as a short
  readable email line.

The alerts topic and its KMS key must allow `events.amazonaws.com` to publish
(the `alerts` and `kms` modules' `publisher_services` / `service_principals`).

Used by: `projects/03-ecs-fargate` (Step 10).