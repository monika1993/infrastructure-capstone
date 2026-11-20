# -----------------------------------------------------------------------------
# outputs.tf (module: kms)
# Values this module hands back. Other modules use key_arn to say
# "lock my data with THIS key".
# -----------------------------------------------------------------------------

output "key_arn" {
  description = "Full AWS address of the key. Other modules use this."
  value       = aws_kms_key.this.arn
}

output "key_id" {
  description = "Short ID of the key."
  value       = aws_kms_key.this.key_id
}

output "alias_name" {
  description = "Friendly name, e.g. alias/retailco-webapp-dev."
  value       = aws_kms_alias.this.name
}

output "alias_arn" {
  description = "Full AWS address of the alias."
  value       = aws_kms_alias.this.arn
}