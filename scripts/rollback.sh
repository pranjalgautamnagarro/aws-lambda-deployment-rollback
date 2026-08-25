#!/usr/bin/env bash
set -e

FUNCTION_NAME="${FUNCTION_NAME:-poc-versioned-lambda}"
ALIAS_NAME="${ALIAS_NAME:-prod}"
AWS_REGION="${AWS_REGION:-us-east-1}"
TARGET_VERSION="$1"

# 1. Parameter Validation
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

# 2. Fetch current active version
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

# 3. Shift Alias Pointer to Target Version instantly
echo "[INFO] Updating alias '$ALIAS_NAME' pointer to Version $TARGET_VERSION..."
aws lambda update-alias \
  --function-name "$FUNCTION_NAME" \
  --name "$ALIAS_NAME" \
  --function-version "$TARGET_VERSION" \
  --region "$AWS_REGION" > /dev/null

echo "[SUCCESS] Alias '$ALIAS_NAME' successfully shifted from Version $CURRENT_VERSION to Version $TARGET_VERSION!"

# 4. Verify health of rolled-back version
echo "[INFO] Running post-rollback smoke test..."
if "$SCRIPT_DIR/smoke_test.sh"; then
    echo "[ROLLBACK SUCCESS] Target Version $TARGET_VERSION verified healthy!"
    exit 0
else
    echo "[CRITICAL WARNING] Smoke test failed on target Version $TARGET_VERSION!"
    exit 1
fi
