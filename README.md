# AWS Lambda Versioned Deployment & Zero-Rebuild Rollback POC

A production-ready POC demonstrating AWS Lambda versioned deployment, alias management, automated post-deployment smoke testing, and zero-rebuild rollbacks.

---

## 🏗 Architecture & Core Design Principles

### Key Best Practice Principles
1. **Separation of Responsibilities**:
   - **Terraform**: Provisions baseline infrastructure (IAM Execution Roles, Lambda function skeleton, CloudWatch log groups, and initial `prod` alias pointing to Version 1).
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
    C --> D[Retrieve Active Version & New Published Version]
    D --> E[Update Alias 'prod' to New Version\n`aws lambda update-alias`]
    E --> F[Run Smoke/Health Test against 'prod' Alias]
    F -->|"Pass (HTTP 200)"| G[Success: Keep New Version on Alias]
    F -->|"Fail (HTTP 500 / Error)"| H[Failure: Automatic Rollback Alias to Previous Version]
    H --> I[Notify & Fail Pipeline]
```

---

## 📁 Repository Directory Structure

```
aws-lambda-poc/
├── .github/
│   └── workflows/
│       ├── deploy.yaml           # Tag-triggered CI deployment & auto-rollback
│       └── rollback.yaml         # One-click manual workflow dispatch rollback UI
├── src/
│   └── index.py                 # Lambda function handler with failure simulation mode
├── terraform/
│   ├── main.tf                  # IAM role, Lambda function (publish=true), prod alias (ignore_changes)
│   ├── variables.tf             # Input variables
│   ├── outputs.tf               # Infrastructure outputs
│   └── terraform.tfvars.example # Example configuration file
├── scripts/
│   ├── package.sh               # Zip packager
│   ├── deploy.sh                # Version publisher, alias router, smoke test & auto-rollback handler
│   ├── smoke_test.sh            # Live alias health checker
│   └── rollback.sh              # Zero-rebuild manual rollback script
└── README.md                    # Comprehensive repository documentation
```

---

## ⚡ Quick Start & Execution Guide

### 1. Initialize Baseline Infrastructure (Terraform)
```bash
cd terraform
terraform init
terraform apply -auto-approve
cd ..
```

### 2. Deploy New Version & Run Auto-Smoke Test
```bash
./scripts/deploy.sh
```

### 3. Test Automated Rollback (Simulate Failure)
1. Edit `src/index.py` and set `simulate_failure = True`.
2. Run `./scripts/deploy.sh`.
3. The deployment script will detect the HTTP 500 error during smoke testing and **automatically revert `prod` to the previous version**.

### 4. Zero-Rebuild Manual Rollback
To instantly shift the `prod` alias to any previous version (e.g. Version 1) in under 1 second:
```bash
./scripts/rollback.sh 1
```

---

## 🤖 CI/CD with GitHub Actions

### Required GitHub Secrets
In GitHub Repository **Settings ➔ Secrets and variables ➔ Actions**:
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_REGION` (`us-east-1`)

### Trigger Automated Tag Deployment
```bash
git tag v1.0.1
git push origin v1.0.1
```

### Trigger Manual One-Click Rollback UI
Go to **Actions** tab ➔ **Manual Lambda Rollback** ➔ **Run workflow** ➔ Enter target version number ➔ Click **Run workflow**.
