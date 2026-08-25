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

# 1. Package code artifact
"$SCRIPT_DIR/package.sh"

# 2. Fetch current active alias version BEFORE deploy (for rollback target)
echo "[INFO] Fetching active version for alias '$ALIAS_NAME'..."
PREVIOUS_VERSION=$(aws lambda get-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --region "$AWS_REGION" \
  --query FunctionVersion --output text 2>/dev/null || echo "1")

echo "[INFO] Active pre-deployment version: $PREVIOUS_VERSION"

# 3. Upload code & Publish new immutable version
echo "[INFO] Uploading code package and publishing new version..."
NEW_VERSION=$(aws lambda update-function-code \
  --function-name "$FUNCTION_NAME" \
  --zip-file "fileb://$ROOT_DIR/build/function.zip" \
  --publish \
  --region "$AWS_REGION" \
  --query Version --output text)

echo "[SUCCESS] Published new immutable Version: $NEW_VERSION"

# 4. Update production alias to point to NEW_VERSION
echo "[INFO] Pointing alias '$ALIAS_NAME' to Version $NEW_VERSION..."
aws lambda update-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --function-version "$NEW_VERSION" \
  --region "$AWS_REGION" > /dev/null

echo "[SUCCESS] Alias '$ALIAS_NAME' successfully routed to Version $NEW_VERSION"

# 5. Run post-deployment smoke test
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
