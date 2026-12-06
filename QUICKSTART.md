# QUICKSTART - configure, build, deploy, validate, clean up

The exact command sequence for the TechVantageSolutions Banking DevSecOps project. Run from the project root unless a `cd` is shown. Replace `<...>` placeholders. Nothing here contains or requires a hard-coded credential.

## 0. Variables (every shell)

```bash
export AWS_REGION=ap-south-1                      # your region
export EKS_CLUSTER_NAME=banking-training-eks      # your EXISTING cluster
export NAMESPACE=banking-dev
export GITHUB_ORG=<your-github-org>
```

## 1. Verify tools and access (admin workstation / cloud shell)

```bash
scripts/preflight-check.sh                                  # tools, Docker, AWS identity, cluster, ECR, RBAC
# Only if you need a self-hosted runner (private EKS endpoint / internal SonarQube):
#   sudo RUNNER_USER=runner scripts/install-runner-tools.sh  then register it with label banking-runner
```

## 2. One-time AWS and cluster configuration (administrator)

```bash
# 2a. GitHub OIDC provider + deploy role banking-gha-deployer (dry run first, then apply)
export GITHUB_ORG="${GITHUB_ORG}"
aws/iam/setup-github-oidc.sh
aws/iam/setup-github-oidc.sh --apply

# 2b. EKS access entry + namespace banking-dev (Pod Security restricted) + namespaced RBAC
aws/eks-access/setup-eks-access.sh --dry-run
aws/eks-access/setup-eks-access.sh

# 2c. Four ECR repositories (immutable tags, scan on push, lifecycle policy)
scripts/create-ecr-repositories.sh

# 2d. Validate the existing infrastructure
scripts/validate-environment.sh
```

## 3. Build and test locally (optional but recommended)

```bash
for s in customer account transaction; do (cd banking-$s-api && mvn -B -ntp verify); done
(cd banking-frontend && npm ci && npm run lint && npm run test:ci && npm run build)
docker compose up --build -d          # full stack on localhost:8080-8083
scripts/smoke-test.sh --local
docker compose down
```

## 4. Push the four repositories to GitHub

```bash
for r in banking-customer-api banking-account-api banking-transaction-api banking-frontend; do
  (cd "$r" && git init -b main && git add . && git commit -m "Initial import" \
     && git remote add origin "https://github.com/${GITHUB_ORG}/${r}.git" && git push -u origin main)
done
```

## 5. Configure GitHub (documentation/08-GITHUB-ACTIONS-SETUP.md)

```bash
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
for r in banking-customer-api banking-account-api banking-transaction-api banking-frontend; do
  gh variable set BANKING_AWS_REGION  --repo "${GITHUB_ORG}/${r}" --body "${AWS_REGION}"
  gh variable set BANKING_EKS_CLUSTER --repo "${GITHUB_ORG}/${r}" --body "${EKS_CLUSTER_NAME}"
  gh variable set SONAR_HOST_URL      --repo "${GITHUB_ORG}/${r}" --body "https://<sonarqube>"
  gh secret set SONAR_TOKEN           --repo "${GITHUB_ORG}/${r}" --body "<sonar-token>"
  # Environment "dev" (create it in Settings > Environments, deployment branches: main), then:
  gh secret set AWS_DEPLOY_ROLE_ARN --env dev --repo "${GITHUB_ORG}/${r}" \
    --body "arn:aws:iam::${ACCOUNT}:role/banking-gha-deployer"
done
```

Optional: `gh variable set BANKING_RUNNER --body banking-runner` for a self-hosted runner; branch protection on `main` requiring the check "Build, test and security gates".

## 6. Deploy - in dependency order (push to main deploys automatically; or run manually)

```bash
for r in banking-customer-api banking-account-api banking-transaction-api banking-frontend; do
  gh workflow run ci-cd.yml --repo "${GITHUB_ORG}/${r}" -f deploy=true
  sleep 10; gh run watch --repo "${GITHUB_ORG}/${r}" --exit-status
done
```

Manual alternative for one service (after pushing an image):

```bash
cd banking-customer-api
helm upgrade --install customer-api helm/customer-api -n "$NAMESPACE" \
  -f helm/customer-api/values.yaml -f helm/customer-api/values-dev.yaml \
  --set image.repository="$ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com/banking/customer-api" \
  --set-string image.tag=<tag-from-ecr> --wait --timeout 6m
cd ..
```

## 7. Validate

```bash
aws eks update-kubeconfig --name "$EKS_CLUSTER_NAME" --region "$AWS_REGION"
helm -n "$NAMESPACE" list
scripts/validate-deployment.sh          # Helm, rollout, endpoints, images, in-cluster DNS
scripts/smoke-test.sh                   # functional checks of all four components
kubectl -n "$NAMESPACE" port-forward svc/frontend 8080:8080   # open http://localhost:8080
```

## 8. Rollback (if needed)

```bash
gh workflow run rollback.yml --repo "${GITHUB_ORG}/banking-customer-api" -f reason="bad release"   # previous revision
# or directly:
helm -n "$NAMESPACE" history customer-api
helm -n "$NAMESPACE" rollback customer-api <REVISION> --wait --timeout 5m
```

## 9. Clean up (project resources only - never the cluster, nodes or VPC)

```bash
scripts/cleanup.sh                                             # Helm releases only
scripts/cleanup.sh --delete-namespace --delete-ecr --delete-access --yes   # end of course
aws iam delete-role-policy --role-name banking-gha-deployer --policy-name banking-ecr-eks-deploy
aws iam delete-role --role-name banking-gha-deployer
```

## 10. Re-run the offline validation suite (optional)

```bash
python3 validation/check_workflow_drift.py .             # the four repositories' workflows have not drifted
validation/run-offline-validation.sh
```
