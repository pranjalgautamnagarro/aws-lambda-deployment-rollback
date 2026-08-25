#!/usr/bin/env bash
set -e

FUNCTION_NAME="${FUNCTION_NAME:-poc-versioned-lambda}"
ALIAS_NAME="${ALIAS_NAME:-prod}"
AWS_REGION="${AWS_REGION:-us-east-1}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
RESPONSE_FILE="$ROOT_DIR/build/smoke_response.json"

mkdir -p "$ROOT_DIR/build"

echo "[SMOKE TEST] Invoking function alias: $FUNCTION_NAME:$ALIAS_NAME..."

# Invoke Lambda via alias
INVOKE_OUTPUT=$(aws lambda invoke \
  --function-name "$FUNCTION_NAME:$ALIAS_NAME" \
  --region "$AWS_REGION" \
  --payload '{}' \
  "$RESPONSE_FILE" 2>&1) || INVOKE_STATUS=$?

if [ "${INVOKE_STATUS:-0}" -ne 0 ]; then
    echo "[SMOKE TEST ERROR] AWS CLI invocation failed with exit code ${INVOKE_STATUS}:"
    echo "$INVOKE_OUTPUT"
    exit 1
fi

# 1. Assert AWS Lambda runtime success (No FunctionError)
if echo "$INVOKE_OUTPUT" | grep -q "FunctionError"; then
    echo "[SMOKE TEST FAILED] AWS Lambda returned FunctionError!"
    cat "$RESPONSE_FILE"
    exit 1
fi

if [ ! -f "$RESPONSE_FILE" ]; then
    echo "[SMOKE TEST FAILED] Response output file was not created!"
    exit 1
fi

echo "[SMOKE TEST] Response payload received:"
cat "$RESPONSE_FILE"
echo ""

# 2. Assert Application status code (must contain statusCode 200)
if grep -q '"statusCode": 200' "$RESPONSE_FILE"; then
    echo "[SMOKE TEST PASSED] Healthy response (statusCode 200) received!"
    exit 0
else
    echo "[SMOKE TEST FAILED] Expected statusCode 200, but test failed!"
    exit 1
fi
