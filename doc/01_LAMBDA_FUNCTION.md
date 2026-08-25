# Step 1: Lambda Application Code (`src/index.py`)

## Concept & Requirements

The application code is an AWS Lambda handler written in Python 3.12, located in [`src/index.py`](file:///home/pranjalgautam/aws-lambda-poc/src/index.py).

### Key Responsibilities:
1. **Entrypoint Handler**: Receives `event` and `context` objects from AWS Lambda runtime.
2. **Version Response**: Reads the `APP_VERSION` environment variable to report which version is actively processing the request.
3. **Simulated Failure Mode**: Reads the `SIMULATE_FAILURE` environment variable. If set to `"true"`, it outputs an HTTP 500 status code to simulate an unhealthy deployment. This allows us to test **automated smoke test failure and zero-rebuild rollback**!

---

## Code Implementation

```python
import json
import os

def handler(event, context):
    """
    AWS Lambda Handler Function
    """
    # 1. Environment Variable to simulate failure during testing
    simulate_failure = os.environ.get("SIMULATE_FAILURE", "false").lower() == "true"
    
    # 2. Application version identifier
    app_version = os.environ.get("APP_VERSION", "1.0.0")
    
    # 3. Simulate failure scenario for smoke test testing
    if simulate_failure:
        print(f"[ERROR] Simulated failure triggered for version {app_version}")
        return {
            "statusCode": 500,
            "body": json.dumps({
                "status": "ERROR",
                "message": "Health check failed! Simulated error for testing auto-rollback.",
                "version": app_version,
                "function_arn": getattr(context, 'invoked_function_arn', 'local-test-arn')
            })
        }
    
    # 4. Normal healthy response
    print(f"[INFO] Healthy request processed for version {app_version}")
    return {
        "statusCode": 200,
        "body": json.dumps({
            "status": "HEALTHY",
            "message": "Lambda service operating normally.",
            "version": app_version,
            "function_arn": getattr(context, 'invoked_function_arn', 'local-test-arn')
        })
    }
```

---

## Verification
- Can be run locally using Python or packaged into a zip file for Lambda invocation.
