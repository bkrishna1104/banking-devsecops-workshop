# 10 - Amazon ECR Setup

Diagrams: [7 - publishing](../architecture/07-docker-image-publishing-to-ecr.mmd), [8 - image pull](../architecture/08-ecr-to-eks-image-pull-flow.mmd).

## Repositories

`banking/customer-api`, `banking/account-api`, `banking/transaction-api`, `banking/frontend`.
URI pattern: `<AWS_ACCOUNT_ID>.dkr.ecr.<AWS_REGION>.amazonaws.com/banking/<app>`. Account and region are always variables. The pipeline discovers the account with `aws sts get-caller-identity`.

## Create / validate

```bash
export AWS_REGION=ap-south-1
scripts/create-ecr-repositories.sh                 # idempotent create + configure
scripts/create-ecr-repositories.sh --validate-only # read-only check
```

Equivalent AWS CLI for one repository:

```bash
aws ecr create-repository --repository-name banking/customer-api \
  --image-tag-mutability IMMUTABLE \
  --image-scanning-configuration scanOnPush=true \
  --encryption-configuration encryptionType=AES256 \
  --tags Key=Project,Value=banking-training
aws ecr put-lifecycle-policy --repository-name banking/customer-api \
  --lifecycle-policy-text file://aws/ecr/lifecycle-policy.json
aws ecr describe-repositories --repository-names banking/customer-api \
  --query 'repositories[0].[repositoryUri,imageTagMutability,imageScanningConfiguration.scanOnPush]'
```

## Authentication and push

```bash
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
REGISTRY=$ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com
export DOCKER_CONFIG=$(mktemp -d)        # keep the 12h token out of ~/.docker (the workflow logs out in its cleanup step)
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $REGISTRY
docker tag customer-api:1.0.0-42-a1b2c3d $REGISTRY/banking/customer-api:1.0.0-42-a1b2c3d
docker push $REGISTRY/banking/customer-api:1.0.0-42-a1b2c3d
aws ecr describe-images --repository-name banking/customer-api --image-ids imageTag=1.0.0-42-a1b2c3d
rm -rf "$DOCKER_CONFIG"
```

## Required IAM permissions

CI deploy role (`banking-gha-deployer`): `ecr:GetAuthorizationToken` (`*`) plus `BatchCheckLayerAvailability, InitiateLayerUpload, UploadLayerPart, CompleteLayerUpload, PutImage, BatchGetImage, GetDownloadUrlForLayer, DescribeImages, DescribeRepositories, DescribeImageScanFindings, ListImages` on `repository/banking/*`. Worker nodes: pull-only. Repository administration (create/delete/lifecycle): a separate admin policy, not the CI role. Details are in 09-AWS-IAM-CONFIGURATION.md.

## Tagging strategy

| Tag | Example | Pushed? | Purpose |
|---|---|---|---|
| `<semver>-<build>-<sha7>` | `1.0.0-42-a1b2c3d` | **yes** (only tag pushed) | unique per build; deployable; traceable to version, workflow run and commit |
| `git-<full sha>` | `git-a1b2c3d4e5...` | no (local only) | local traceability on the runner |
| `latest` | - | **never** | ambiguous; impossible with immutable tags; breaks rollbacks |

Why the build number is included: rebuilding the *same commit* (e.g. after a base-image fix) must create a *new* tag, because immutable repositories reject reuse.

## Image scanning configuration

- **Scan on push (basic)** gives a second opinion after the Trivy gate: `aws ecr describe-image-scan-findings --repository-name banking/customer-api --image-id imageTag=<tag>`.
- Optional: **Amazon Inspector enhanced scanning** continuously re-scans images as new CVEs are published: `aws ecr put-registry-scanning-configuration --scan-type ENHANCED --rules '[{"scanFrequency":"CONTINUOUS_SCAN","repositoryFilters":[{"filter":"banking/*","filterType":"WILDCARD"}]}]'` (incurs cost).

## Lifecycle policy (`aws/ecr/lifecycle-policy.json`)

1. Expire untagged images after 7 days (layers left by failed pushes).
2. Keep only the 30 most recent images per repository (DEV). Production would keep every image that was ever deployed, or use date-based retention aligned with audit requirements.

Preview before applying: `aws ecr start-lifecycle-policy-preview --repository-name banking/customer-api --lifecycle-policy-text file://aws/ecr/lifecycle-policy.json`.

## Immutable tag configuration

`aws ecr put-image-tag-mutability --repository-name banking/customer-api --image-tag-mutability IMMUTABLE`. Pushing an existing tag then fails with `tag invalid ... cannot be overwritten because the repository is immutable` (demonstrated in Lab 24).

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `no basic auth credentials` on push | not logged in / token expired (12h) / different DOCKER_CONFIG | re-run login in the same shell |
| `AccessDeniedException ... GetAuthorizationToken` | missing auth permission | scenario 10 |
| `denied: ... not authorized to perform: ecr:InitiateLayerUpload` | publish policy scoped to another repo | scenario 11 |
| `name unknown: The repository ... does not exist` | repository not created / wrong region | `create-ecr-repositories.sh` |
| `tag invalid ... immutable` | tag reuse | new build number |
| Pods `ImagePullBackOff` | node role / networking / wrong tag | scenario 14 |
