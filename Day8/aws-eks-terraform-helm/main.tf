
data "aws_caller_identity" "current" {}

output "account_id" {
  description = "AWS account ID currently being used"
  value       = data.aws_caller_identity.current.account_id
}

output "user_arn" {
  description = "AWS identity ARN"
  value       = data.aws_caller_identity.current.arn
}

