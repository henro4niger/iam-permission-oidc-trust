output "aws_account_id" {
  description = "AWS account ID resolved from active CLI credentials"
  value       = data.aws_caller_identity.current.account_id
}

output "cicd_role_arn" {
  description = "ARN of the OIDC-authenticated CI/CD role"
  value       = aws_iam_role.cicd_oidc_role.arn
}

output "permission_boundary_arn" {
  description = "ARN of the IAM permission boundary"
  value       = aws_iam_policy.pipeline_permission_boundary.arn
}

output "ssm_remediation_role_arn" {
  description = "ARN of the SSM remediation role used by AWS Config"
  value       = aws_iam_role.ssm_config_remediation.arn
}

output "config_rule_name" {
  description = "Name of the AWS Config rule"
  value       = aws_config_config_rule.iam_access_key_age.name
}