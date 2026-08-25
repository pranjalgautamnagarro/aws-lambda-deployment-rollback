# Step 7: End-to-End Execution Walkthrough

This guide walks you through testing the entire infrastructure, versioning, automated rollback, manual zero-rebuild rollback, and GitHub Actions pipelines.

---

## 📋 Prerequisites

Before starting, ensure you have:
1. **AWS CLI** installed (`aws --version`) and configured with valid credentials (`aws configure` or environment variables `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION`).
2. **Terraform** installed (`terraform -version` >= 1.5.0).
3. **Zip utility** installed (`zip -v`).

---

## 🚀 Phase 1: Initialize Baseline Infrastructure (Terraform)

Run Terraform to provision IAM execution role, CloudWatch log groups, initial Lambda function, and publish **Version 1** bound to the `prod` alias:

```bash
cd terraform
terraform init
terraform apply -auto-approve
cd ..
```

### Expected Output:
- Creates IAM Role `poc-versioned-lambda-exec-role`.
- Creates Lambda Function `poc-versioned-lambda`.
- Publishes **Version 1**.
- Creates Alias `prod` pointing to Version `1`.

Verify using AWS CLI:
```bash
aws lambda get-alias --function-name poc-versioned-lambda --name prod
```

---

## 📦 Phase 2: Deploy Version 2 (Successful Deployment)

1. Open `src/index.py` and change `APP_VERSION`:
   ```python
   app_version = os.environ.get("APP_VERSION", "2.0.0")
   ```
2. Execute the deployment script:
   ```bash
   ./scripts/deploy.sh
   ```

### What happens behind the scenes:
1. `scripts/package.sh` creates `build/function.zip`.
2. AWS CLI uploads code and publishes **Version 2**.
3. Alias `prod` is updated to point to **Version 2**.
4. `scripts/smoke_test.sh` invokes `poc-versioned-lambda:prod` ➔ Returns HTTP 200 ➔ **Keeps Version 2 active**.

---

## 💥 Phase 3: Deploy Version 3 (Simulate Failure & Auto-Rollback)

Now test our automated safety net by simulating a faulty deployment!

1. Open `src/index.py` and set default failure to `True` (or edit `SIMULATE_FAILURE`):
   ```python
   simulate_failure = True
   ```
2. Execute the deployment script:
   ```bash
   ./scripts/deploy.sh
   ```

### What happens behind the scenes:
1. AWS CLI uploads code and publishes **Version 3**.
2. Alias `prod` is updated to point to **Version 3**.
3. `scripts/smoke_test.sh` invokes `poc-versioned-lambda:prod` ➔ Returns **HTTP 500 (FAILED)**.
4. `scripts/deploy.sh` intercepts failure ➔ Executes **Auto-Rollback** ➔ Reverts alias `prod` back to **Version 2**!

Verify alias still points to Version 2:
```bash
aws lambda get-alias --function-name poc-versioned-lambda --name prod --query FunctionVersion --output text
# Output should be: 2
```

---

## ⏪ Phase 4: Manual Zero-Rebuild Rollback

Revert the `prod` alias pointer directly to **Version 1** without compiling code or uploading zips:

```bash
./scripts/rollback.sh 1
```

### What happens behind the scenes:
1. Script shifts `prod` alias pointer from Version 2 to **Version 1** in ~1 second.
2. `scripts/smoke_test.sh` verifies Version 1 is healthy.

---

## 🤖 Phase 5: Run via GitHub Actions

1. Commit and push code to your GitHub repository.
2. In GitHub Repository settings, navigate to **Settings ➔ Secrets and variables ➔ Actions** and add:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`
   - `AWS_REGION`
3. **Trigger Automated Deployment**:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```
4. **Trigger Manual Rollback**:
   - Go to **Actions** tab ➔ **Manual Lambda Rollback**.
   - Click **Run workflow** ➔ Enter target version (e.g. `1`) ➔ Click **Run workflow**.
