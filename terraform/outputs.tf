output "function_name" {
  value       = aws_lambda_function.demo_lambda.function_name
  description = "The name of the Lambda function"
}

output "function_arn" {
  value       = aws_lambda_function.demo_lambda.arn
  description = "The ARN of the Lambda function"
}

output "alias_name" {
  value       = aws_lambda_alias.prod_alias.name
  description = "The active Lambda alias name"
}

output "alias_arn" {
  value       = aws_lambda_alias.prod_alias.arn
  description = "The ARN of the Lambda prod alias"
}

output "initial_published_version" {
  value       = aws_lambda_function.demo_lambda.version
  description = "The initial version published by Terraform"
}
