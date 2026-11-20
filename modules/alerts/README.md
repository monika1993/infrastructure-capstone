# Module: alerts

One alert "mailbox" (SNS topic) that alarms send to, plus the email list
behind it. Used by all three projects.

```
CloudWatch alarm ──► SNS topic (mailbox) ──► email ──► the team
```

## What it builds

| Resource | How many | Why it exists |
|---|---|---|
| SNS topic | 1 | The mailbox. Name: `<name_prefix>-alerts`. Messages are encrypted with our KMS key. |
| Topic policy | 1 | The rules for who may send messages into the topic. |
| Email subscription | 1 per address | Delivers each message by email. **Each person must click "Confirm subscription" in the first email from AWS.** |

## The topic policy rules

| Rule | Meaning |
|---|---|
| `AccountManagesTopic` | This AWS account manages the topic (the normal default). |
| `AllowAwsServicesToPublish` | Listed AWS services (CloudWatch alarms) may send messages, only on behalf of this account. |
| `DenyInsecureTransport` | Refuse any message not sent over HTTPS. |

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-webapp-dev` |
| `email_addresses` | `[]` | Who receives the alerts. Must be valid emails. |
| `kms_key_arn` | `null` | Encryption key (from the kms module). `null` = not encrypted. |
| `publisher_services` | `["cloudwatch.amazonaws.com"]` | AWS services allowed to send messages |
| `tags` | `{}` | Extra labels |

## Outputs

| Name | Used by |
|---|---|
| `topic_arn` | Monitoring alarms (step 9), cost alerts (Project 3) |
| `topic_name` | Information |
| `subscribed_emails` | Information |

## Good to know

- An unconfirmed email subscription receives nothing. AWS deletes it automatically after 3 days.
- If the KMS key does not allow `cloudwatch.amazonaws.com`, alarms cannot send to an encrypted topic. The kms module's `service_principals` handles this.
- Test the mailbox any time:
  `aws sns publish --topic-arn <topic arn> --subject "Test" --message "Hello"`