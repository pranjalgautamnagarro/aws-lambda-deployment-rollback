terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# -----------------------------------------------------------------------------
# 1. IAM Execution Role & Policy for Lambda
# -----------------------------------------------------------------------------
resource "aws_iam_role" "lambda_role" {
  name = "${var.function_name}-exec-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic_logs" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# -----------------------------------------------------------------------------
# 2. Package Initial ZIP payload for Bootstrap
# -----------------------------------------------------------------------------
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../src/index.py"
  output_path = "${path.module}/initial_bootstrap.zip"
}

# -----------------------------------------------------------------------------
# 3. Lambda Function definition (publish = true creates Version 1)
# -----------------------------------------------------------------------------
resource "aws_lambda_function" "demo_lambda" {
  function_name    = var.function_name
  role             = aws_iam_role.lambda_role.arn
  handler          = "index.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  # KEY CONCEPT: publish = true instructs AWS to immediately assign a numerical version (Version 1)
  publish = true

  environment {
    variables = {
      APP_VERSION      = "1.0.0"
      SIMULATE_FAILURE = "false"
    }
  }

  tags = {
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# -----------------------------------------------------------------------------
# 4. Lambda Alias ('prod')
# -----------------------------------------------------------------------------
resource "aws_lambda_alias" "prod_alias" {
  name          = var.alias_name
  function_name = aws_lambda_function.demo_lambda.function_name

  # Bind initial alias directly to the newly published numerical version (Version 1)
  function_version = aws_lambda_function.demo_lambda.version

  # KEY CONCEPT: lifecycle ignore_changes
  # Prevents Terraform from reverting the alias pointer when CI/CD updates it later!
  lifecycle {
    ignore_changes = [
      function_version,
      routing_config
    ]
  }
}
