# Step 2: Infrastructure as Code with Terraform (`terraform/`)

## Concept & Architecture

Terraform is responsible for provisioning static infrastructure resources once during initial setup:
- IAM Execution Role & CloudWatch logging policies.
- Packaging baseline zip payload (`initial_bootstrap.zip`).
- AWS Lambda Function with `publish = true` (publishing immutable **Version 1**).
- Lambda Alias `prod` pointing directly to Version 1.

---

## The Critical Best Practice: `ignore_changes`

```hcl
resource "aws_lambda_alias" "prod_alias" {
  name             = var.alias_name
  function_name    = aws_lambda_function.demo_lambda.function_name
  function_version = aws_lambda_function.demo_lambda.version

  lifecycle {
    ignore_changes = [
      function_version,
      routing_config
    ]
  }
}
```

### Why is `ignore_changes` mandatory?
Without `ignore_changes`, every time an engineer runs `terraform apply`, Terraform would detect that the `prod` alias on AWS points to Version 2 or Version 3 (updated by CI/CD), and **revert it back to Version 1**. 

`ignore_changes` instructs Terraform to manage initial creation, but step aside so CI/CD has total authority over alias pointer shifts.

---

## Terraform File Definitions

### 1. `terraform/variables.tf`
Defines input parameters (`aws_region`, `function_name`, `alias_name`, `environment`).

### 2. `terraform/main.tf`
Main configuration declaring IAM roles, archive packaging data source, Lambda function (`publish = true`), and the `prod` alias.

### 3. `terraform/outputs.tf`
Exports `function_name`, `function_arn`, `alias_name`, `alias_arn`, and `initial_published_version`.

### 4. `terraform/terraform.tfvars.example`
Template configuration file for local environment custom settings.
