#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - GitHub Actions -> AWS trust via OIDC (least privilege)
#
#   1. IAM OIDC identity provider for token.actions.githubusercontent.com (created if missing;
#      account-level, shared with any other repositories that already use it)
#   2. IAM role "banking-gha-deployer" that ONLY the four banking repositories, and ONLY jobs
#      running in their GitHub environment "dev", can assume (sub = repo:<org>/<repo>:environment:dev)
#   3. Inline permissions: ECR auth token, push/pull on banking/*, eks:DescribeCluster on ONE cluster
#
# No access keys are created. DRY-RUN BY DEFAULT; use --apply to execute.
#
# Usage:
#   export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks GITHUB_ORG=<org-or-user>
#   aws/iam/setup-github-oidc.sh [--apply]
# =====================================================================================
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPLY=false
[[ "${1:-}" == "--apply" ]] && APPLY=true
DEPLOY_ROLE_NAME="${DEPLOY_ROLE_NAME:-banking-gha-deployer}"
OIDC_HOST="token.actions.githubusercontent.com"
OUT_DIR="$(mktemp -d)"
trap 'rm -rf "${OUT_DIR}"' EXIT

: "${AWS_REGION:?Set AWS_REGION}"
: "${EKS_CLUSTER_NAME:?Set EKS_CLUSTER_NAME}"
: "${GITHUB_ORG:?Set GITHUB_ORG (GitHub organisation or user that owns the four repositories)}"
AWS_ACCOUNT_ID="${AWS_ACCOUNT_ID:-$(aws sts get-caller-identity --query Account --output text)}"

render() {
  sed -e "s|\${AWS_ACCOUNT_ID}|${AWS_ACCOUNT_ID}|g" -e "s|\${AWS_REGION}|${AWS_REGION}|g" \
      -e "s|\${EKS_CLUSTER_NAME}|${EKS_CLUSTER_NAME}|g" -e "s|\${GITHUB_ORG}|${GITHUB_ORG}|g" "$1"
}
for f in banking-gha-deployer-trust-policy cicd-deploy-role-permissions; do
  render "${SCRIPT_DIR}/${f}.json" > "${OUT_DIR}/${f}.json"
  python3 -m json.tool "${OUT_DIR}/${f}.json" >/dev/null
done

run() { echo "+ $*"; if [[ "${APPLY}" == true ]]; then "$@"; fi; }

echo "== Trust policy (who may assume the role)";  cat "${OUT_DIR}/banking-gha-deployer-trust-policy.json"
echo "== Permissions policy";                      cat "${OUT_DIR}/cicd-deploy-role-permissions.json"
[[ "${APPLY}" == true ]] || echo "== DRY RUN - re-run with --apply to execute the commands below"

PROVIDER_ARN="arn:aws:iam::${AWS_ACCOUNT_ID}:oidc-provider/${OIDC_HOST}"
if aws iam get-open-id-connect-provider --open-id-connect-provider-arn "${PROVIDER_ARN}" >/dev/null 2>&1; then
  echo "OIDC provider already exists: ${PROVIDER_ARN}"
else
  # AWS validates GitHub's certificate chain itself; the thumbprint is required by the API but not used for this host.
  run aws iam create-open-id-connect-provider --url "https://${OIDC_HOST}" \
    --client-id-list sts.amazonaws.com --thumbprint-list 6938fd4d98bab03faadb97b34396831e3780aea1 \
    --tags Key=Project,Value=banking-training
fi

if aws iam get-role --role-name "${DEPLOY_ROLE_NAME}" >/dev/null 2>&1; then
  run aws iam update-assume-role-policy --role-name "${DEPLOY_ROLE_NAME}" \
    --policy-document "file://${OUT_DIR}/banking-gha-deployer-trust-policy.json"
else
  run aws iam create-role --role-name "${DEPLOY_ROLE_NAME}" --max-session-duration 3600 \
    --description "TechVantageSolutions banking training - GitHub Actions DEV deployer (OIDC)" \
    --tags Key=Project,Value=banking-training Key=ManagedBy,Value=techvantage-workshop \
    --assume-role-policy-document "file://${OUT_DIR}/banking-gha-deployer-trust-policy.json"
fi
run aws iam put-role-policy --role-name "${DEPLOY_ROLE_NAME}" --policy-name banking-ecr-eks-deploy \
  --policy-document "file://${OUT_DIR}/cicd-deploy-role-permissions.json"

echo
echo "Store this ARN as secret AWS_DEPLOY_ROLE_ARN in the GitHub environment 'dev' of each repository:"
echo "  arn:aws:iam::${AWS_ACCOUNT_ID}:role/${DEPLOY_ROLE_NAME}"
echo "  e.g.  gh secret set AWS_DEPLOY_ROLE_ARN --env dev --repo ${GITHUB_ORG}/banking-customer-api"
echo "Next: grant Kubernetes access with aws/eks-access/setup-eks-access.sh"
