# Step 5: Zero-Rebuild Manual Rollback (`scripts/rollback.sh`)

## Concept & Mechanics

While automated rollback handles immediate post-deployment failures, operators often need a manual rollback mechanism to revert to a previous stable version (e.g. if a bug is discovered 30 minutes after deployment).

### Why Zero-Rebuild?
Because every deployment creates an immutable, published Lambda numerical version (`Version 1`, `Version 2`, `Version 3`...), all past code snapshots and configuration states remain preserved in AWS Lambda indefinitely. 

To roll back, we **do not re-compile code or re-deploy binaries**. We simply issue a single API call to shift the `prod` alias pointer back to the target version number!

```
Alias 'prod' ───(Before Rollback)───► Version 3 (Faulty)
Alias 'prod' ───(After Rollback)────► Version 2 (Stable)
```

---

## How to Execute a Manual Rollback

There are two ways to execute a manual rollback:

### Method 1: Local Terminal / CLI Command
To roll back to Version 1 manually from your terminal, run:

```bash
./scripts/rollback.sh 1
```

*Or directly using AWS CLI:*
```bash
aws lambda update-alias \
  --function-name poc-versioned-lambda \
  --name prod \
  --function-version 1
```

---

### Method 2: GitHub Actions UI (One-Click Rollback)
In GitHub Actions, you can trigger a manual rollback without touching a terminal:

1. Open your repository on **GitHub**.
2. Click the **Actions** tab.
3. Select **Manual Lambda Rollback** from the left sidebar.
4. Click **Run workflow** dropdown button.
5. Enter the `Target Version Number` (e.g. `1`).
6. Click **Run workflow**.

```
GitHub Actions UI:
┌──────────────────────────────────────────────────┐
│  Manual Lambda Rollback                          │
│  Target Version Number to Rollback to: [ 1 ]     │
│  [ Run workflow ]                                │
└──────────────────────────────────────────────────┘
```

---

## File Content (`scripts/rollback.sh`)

```bash
#!/usr/bin/env bash
set -e

FUNCTION_NAME="${FUNCTION_NAME:-poc-versioned-lambda}"
ALIAS_NAME="${ALIAS_NAME:-prod}"
AWS_REGION="${AWS_REGION:-us-east-1}"
TARGET_VERSION="$1"

if [ -z "$TARGET_VERSION" ]; then
    echo "[ERROR] Missing target version parameter!"
    echo "Usage: ./scripts/rollback.sh <TARGET_VERSION>"
    echo "Example: ./scripts/rollback.sh 1"
    exit 1
fi

echo "=========================================="
echo " Executing Zero-Rebuild Manual Rollback "
echo "=========================================="
echo "[INFO] Function Name : $FUNCTION_NAME"
echo "[INFO] Target Alias  : $ALIAS_NAME"
echo "[INFO] Target Version: $TARGET_VERSION"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. Fetch current active alias version
CURRENT_VERSION=$(aws lambda get-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --region "$AWS_REGION" \
  --query FunctionVersion --output text 2>/dev/null || echo "Unknown")

echo "[INFO] Current version on alias '$ALIAS_NAME': $CURRENT_VERSION"

if [ "$CURRENT_VERSION" == "$TARGET_VERSION" ]; then
    echo "[WARN] Alias '$ALIAS_NAME' is already pointing to Version $TARGET_VERSION. No change needed."
    exit 0
fi

# 2. Update Alias Pointer to Target Version
echo "[INFO] Updating alias '$ALIAS_NAME' pointer to Version $TARGET_VERSION..."
aws lambda update-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --function-version "$TARGET_VERSION" \
  --region "$AWS_REGION" > /dev/null

echo "[SUCCESS] Alias '$ALIAS_NAME' successfully shifted from Version $CURRENT_VERSION to Version $TARGET_VERSION!"

# 3. Run Post-Rollback Smoke Test Verification
echo "[INFO] Running post-rollback smoke test..."
if "$SCRIPT_DIR/smoke_test.sh"; then
    echo "[ROLLBACK SUCCESS] Target Version $TARGET_VERSION verified healthy!"
    exit 0
else
    echo "[CRITICAL WARNING] Smoke test failed on target Version $TARGET_VERSION!"
    exit 1
fi
```
