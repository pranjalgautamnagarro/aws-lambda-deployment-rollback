# Step 4: Smoke Testing & Automated Rollback (`scripts/smoke_test.sh`)

## Concept & Mechanics

A post-deployment smoke test validates that the deployed code is functioning properly in the live environment before traffic continues to flow to it.

If the smoke test succeeds (exits with status code `0`), the deployment is finalized. If it fails (exits with a non-zero status code like `1`), the parent deployment script (`deploy.sh`) immediately intercepts the failure and reverts the `prod` alias pointer back to the previous stable version.

---

## Smoke Test Workflow (`scripts/smoke_test.sh`)

1. **Invoke the Production Alias Endpoint**:
   Uses the AWS CLI to invoke the Lambda function using its alias qualifier (`prod`):
   ```bash
   aws lambda invoke \
     --function-name "$FUNCTION_NAME:$ALIAS_NAME" \
     --payload '{}' \
     response.json
   ```
2. **Parse Status Code & Response Payload**:
   Checks both:
   - AWS CLI Execution Status Code (`FunctionError` should be null/absent).
   - Application Return Status (`statusCode` in `response.json` must be `200`).
3. **Exit Code Assertions**:
   - Return `0` (Success) -> Keeps new deployment active on alias.
   - Return `1` (Failure) -> Triggers automatic alias rollback in `deploy.sh`.

---

## File Content (`scripts/smoke_test.sh`)

```bash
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
  "$RESPONSE_FILE" 2>&1)

# Check AWS CLI execution error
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

# Validate status code in JSON response body
if grep -q '"statusCode": 200' "$RESPONSE_FILE"; then
    echo "[SMOKE TEST PASSED] Healthy response (statusCode 200) received!"
    exit 0
else
    echo "[SMOKE TEST FAILED] Expected statusCode 200, but test failed!"
    exit 1
fi
```
