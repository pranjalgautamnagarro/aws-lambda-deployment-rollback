# Step 6: CI/CD Workflows with GitHub Actions (`.github/workflows/`)

## Concept & Mechanics

The final layer automates deployments and rollbacks in GitHub Actions.

We configure 2 workflow files:
1. `.github/workflows/deploy.yml`: Automatically builds, publishes a version, updates the `prod` alias, runs the smoke test, and executes auto-rollback on failure when a new Git Tag (e.g. `v1.0.0`) is pushed.
2. `.github/workflows/rollback.yml`: Provides a manual **workflow_dispatch** button in the GitHub Actions UI allowing operators to enter a `target_version` and roll back instantly.

---

## Required GitHub Repository Secrets

To allow GitHub Actions to interact with AWS, set these 3 secrets under **Repository Settings ➔ Secrets and variables ➔ Actions**:

- `AWS_ACCESS_KEY_ID`: AWS IAM user Access Key ID
- `AWS_SECRET_ACCESS_KEY`: AWS IAM user Secret Access Key
- `AWS_REGION`: e.g. `us-east-1`

---

## Workflow Definitions

### 1. `.github/workflows/deploy.yml` (Tag Deployment & Auto-Rollback)

```yaml
name: Deploy & Version Lambda

on:
  push:
    tags:
      - 'v*'
  workflow_dispatch:

jobs:
  deploy:
    name: Deploy, Version & Test
    runs-on: ubuntu-latest
    env:
      AWS_REGION: ${{ secrets.AWS_REGION || 'us-east-1' }}
      FUNCTION_NAME: 'poc-versioned-lambda'
      ALIAS_NAME: 'prod'

    steps:
      - name: Checkout Code
        uses: actions/checkout@v4

      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: ${{ env.AWS_REGION }}

      - name: Make Scripts Executable
        run: chmod +x scripts/*.sh

      - name: Deploy & Version Lambda
        run: ./scripts/deploy.sh
```

---

### 2. `.github/workflows/rollback.yml` (Manual Zero-Rebuild Rollback)

```yaml
name: Manual Lambda Rollback

on:
  workflow_dispatch:
    inputs:
      target_version:
        description: 'Target Published Version Number to Rollback to (e.g., 1)'
        required: true
        type: string

jobs:
  rollback:
    name: Rollback Alias Pointer
    runs-on: ubuntu-latest
    env:
      AWS_REGION: ${{ secrets.AWS_REGION || 'us-east-1' }}
      FUNCTION_NAME: 'poc-versioned-lambda'
      ALIAS_NAME: 'prod'

    steps:
      - name: Checkout Code
        uses: actions/checkout@v4

      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          aws-access-key-id: ${{ secrets.AWS_ACCESS_KEY_ID }}
          aws-secret-access-key: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
          aws-region: ${{ env.AWS_REGION }}

      - name: Make Scripts Executable
        run: chmod +x scripts/*.sh

      - name: Execute Manual Rollback
        run: ./scripts/rollback.sh ${{ github.event.inputs.target_version }}
```
