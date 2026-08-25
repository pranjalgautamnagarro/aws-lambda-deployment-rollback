import json
import os

def handler(event, context):
    """
    AWS Lambda Handler Function
    """
    # 1. Environment Variable to simulate failure during testing
    simulate_failure = os.environ.get("SIMULATE_FAILURE", "false").lower() == "true"
    
    # Force simulate_failure to True
    # simulate_failure = True

    # 2. Application version identifier
    # Change "1.0.0" to "2.0.0"
    app_version = os.environ.get("APP_VERSION", "2.0.0")
    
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
