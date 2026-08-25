# AWS Lambda Versioned Deployment & Rollback POC

A production-ready POC demonstrating AWS Lambda versioned deployment, alias management, automated smoke testing, and zero-rebuild rollbacks.

## 🏗 Architecture & Principles

### Key Best Practice Principles
1. **Separation of Concerns**:
   - **Terraform**: Provisions baseline infrastructure (IAM Execution Roles, Lambda Function, CloudWatch log groups, and initial `prod` alias pointing to Version 1).
   - **CI/CD (GitHub Actions)**: Publishes new numerical Lambda versions, shifts alias pointers, runs smoke tests, and executes rollbacks.
2. **Terraform `ignore_changes`**:
   - The `aws_lambda_alias` resource uses `lifecycle { ignore_changes = [function_version] }` so Terraform will never revert alias pointer updates made by CI/CD.
3. **No `$LATEST` in Production**:
   - The `prod` alias **always points to an immutable numerical version** (`1`, `2`, `3`...).
4. **Zero-Rebuild Rollbacks**:
   - Rolling back simply updates the alias pointer to a previously published version using AWS CLI. No rebuild or re-deployment of code binaries is required.

---

## 🔄 Deployment & Rollback Flow

```mermaid
flowchart TD
    A[Git Tag / Push / CI Trigger] --> B[CI Build & Package Zip]
    B --> C[Deploy Code & Publish Version\n`aws lambda update-function-code --publish`]
    C --> D[Retrieve Previous & New Published Version]
    D --> E[Update Alias 'prod' to New Version\n`aws lambda update-alias`]
    E --> F[Run Smoke/Health Test against 'prod']
    F -->|"Pass (200 OK)"| G[Success: Keep New Version on Alias]
    F -->|"Fail (Non-200 / Error)"| H[Failure: Automatic Rollback Alias to Previous Version]
    H --> I[Notify & Fail Pipeline]
```

---

## 📚 Complete Step-by-Step Documentation Guides (`doc/`)

Explore each step of the architecture in detail:

- 📄 [**Step 1: Lambda Application Code (`src/index.py`)**](file:///home/pranjalgautam/aws-lambda-poc/doc/01_LAMBDA_FUNCTION.md)
- 📄 [**Step 2: Infrastructure as Code (`terraform/`)**](file:///home/pranjalgautam/aws-lambda-poc/doc/02_TERRAFORM_IAC.md)
- 📄 [**Step 3: Packaging & Deployment Automation (`scripts/`)**](file:///home/pranjalgautam/aws-lambda-poc/doc/03_PACKAGING_AND_DEPLOYMENT.md)
- 📄 [**Step 4: Smoke Testing & Auto-Rollback (`scripts/`)**](file:///home/pranjalgautam/aws-lambda-poc/doc/04_SMOKE_TESTING_AND_ROLLBACK.md)
- 📄 [**Step 5: Zero-Rebuild Manual Rollback (`scripts/`)**](file:///home/pranjalgautam/aws-lambda-poc/doc/05_MANUAL_ROLLBACK.md)
- 📄 [**Step 6: CI/CD Pipeline Workflows (`.github/workflows/`)**](file:///home/pranjalgautam/aws-lambda-poc/doc/06_GITHUB_ACTIONS_PIPELINE.md)
- 🚀 [**Step 7: End-to-End Execution & Testing Walkthrough**](file:///home/pranjalgautam/aws-lambda-poc/doc/07_EXECUTION_WALKTHROUGH.md)

---

## ⚡ Quick Start Command Summary

```bash
# 1. Initialize Baseline Infrastructure (One-time)
cd terraform && terraform init && terraform apply -auto-approve && cd ..

# 2. Deploy New Version & Run Auto-Smoke Test
./scripts/deploy.sh

# 3. Perform Manual Zero-Rebuild Rollback to Version 1
./scripts/rollback.sh 1
```
