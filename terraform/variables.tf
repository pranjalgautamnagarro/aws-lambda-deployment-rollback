variable "aws_region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region for deployment"
}

variable "function_name" {
  type        = string
  default     = "poc-versioned-lambda"
  description = "Name of the AWS Lambda function"
}

variable "alias_name" {
  type        = string
  default     = "prod"
  description = "Name of the active production alias"
}

variable "environment" {
  type        = string
  default     = "poc"
  description = "Environment name tag"
}
