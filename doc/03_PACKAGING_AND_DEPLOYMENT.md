# Step 3: Packaging & Automated Deployment (`scripts/`)

## Concept & Mechanics

Step 3 introduces the deployment script layer. Rather than using Terraform to deploy application code updates, we use shell scripts and the AWS CLI.

### 1. Packaging (`scripts/package.sh`)
Compresses `src/index.py` into a clean deployment artifact `build/function.zip`.

### 2. Versioned Deployment (`scripts/deploy.sh`)
The core deployment algorithm follows these exact steps:

1. **Query Current Alias Version**:
   Retrieves the version currently assigned to the `prod` alias (`PREVIOUS_VERSION`).
   ```bash
   PREVIOUS_VERSION=$(aws lambda get-alias --function-name $FUNCTION_NAME --name $ALIAS_NAME --query FunctionVersion --output text)
   ```
2. **Package Application Code**:
   Runs `./scripts/package.sh`.
3. **Deploy Code & Publish Immutable Version**:
   Calls AWS CLI with `--publish` flag to create a new numerical version (`NEW_VERSION`).
   ```bash
   NEW_VERSION=$(aws lambda update-function-code \
     --function-name $FUNCTION_NAME \
     --zip-file fileb://build/function.zip \
     --publish \
     --query Version --output text)
   ```
4. **Update Production Alias Pointer**:
   Points alias `prod` to `NEW_VERSION`.
   ```bash
   aws lambda update-alias \
     --function-name $FUNCTION_NAME \
     --name $ALIAS_NAME \
     --function-version $NEW_VERSION
   ```
5. **Execute Smoke Test & Handle Auto-Rollback**:
   Invokes `./scripts/smoke_test.sh`.
   - **If Smoke Test Passes**: Log success; `prod` remains on `NEW_VERSION`.
   - **If Smoke Test Fails**: Automatically revert alias `prod` back to `PREVIOUS_VERSION` immediately!

---

## File Contents

### `scripts/package.sh`
```bash
#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

mkdir -p "$ROOT_DIR/build"
cd "$ROOT_DIR/src"

zip -q -r "$ROOT_DIR/build/function.zip" .

echo "[BUILD] Successfully created package at build/function.zip"
```

### `scripts/deploy.sh`
```bash
#!/usr/bin/env bash
set -e

FUNCTION_NAME="${FUNCTION_NAME:-poc-versioned-lambda}"
ALIAS_NAME="${ALIAS_NAME:-prod}"
AWS_REGION="${AWS_REGION:-us-east-1}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=========================================="
echo " Starting Versioned Lambda Deployment "
echo "=========================================="

# Step 1: Package
"$SCRIPT_DIR/package.sh"

# Step 2: Query Active Alias Version before deploy
echo "[INFO] Fetching current active version for alias '$ALIAS_NAME'..."
PREVIOUS_VERSION=$(aws lambda get-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --region "$AWS_REGION" \
  --query FunctionVersion --output text 2>/dev/null || echo "1")

echo "[INFO] Active pre-deployment version: $PREVIOUS_VERSION"

# Step 3: Deploy & Publish Version
echo "[INFO] Uploading code package and publishing new version..."
NEW_VERSION=$(aws lambda update-function-code \
  --function-name "$FUNCTION_NAME" \
  --zip-file "fileb://$ROOT_DIR/build/function.zip" \
  --publish \
  --region "$AWS_REGION" \
  --query Version --output text)

echo "[SUCCESS] Published new immutable Version: $NEW_VERSION"

# Step 4: Shift Alias Pointer to New Version
echo "[INFO] Pointing alias '$ALIAS_NAME' to Version $NEW_VERSION..."
aws lambda update-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --function-version "$NEW_VERSION" \
  --region "$AWS_REGION" > /dev/null

echo "[SUCCESS] Alias '$ALIAS_NAME' successfully routed to Version $NEW_VERSION"

# Step 5: Execute Smoke Test with Auto-Rollback Handler
echo "[INFO] Waiting for Lambda version to become Active..."
aws lambda wait function-active --function-name "$FUNCTION_NAME:$ALIAS_NAME" --region "$AWS_REGION" 2>/dev/null || sleep 3

echo "[INFO] Running post-deployment health check (Smoke Test)..."

if "$SCRIPT_DIR/smoke_test.sh"; then
    echo "[DEPLOYMENT SUCCESS] Smoke test passed! Keeping Version $NEW_VERSION active on alias '$ALIAS_NAME'."
    exit 0
else
    echo "--------------------------------------------------------"
    echo "[CRITICAL FAILURE] Smoke test failed for Version $NEW_VERSION!"
    echo "[AUTO-ROLLBACK] Reverting alias '$ALIAS_NAME' back to Version $PREVIOUS_VERSION..."
    echo "--------------------------------------------------------"

    aws lambda update-alias \
      --function-name "$FUNCTION_NAME" \
      --name "$ALIAS_NAME" \
      --function-version "$PREVIOUS_VERSION" \
      --region "$AWS_REGION" > /dev/null

    echo "[ROLLBACK COMPLETE] Alias '$ALIAS_NAME' safely reverted to Version $PREVIOUS_VERSION."
    exit 1
fi
```
