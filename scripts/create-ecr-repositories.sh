#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - create/validate the four Amazon ECR repositories.
# Idempotent: existing repositories are re-configured, never recreated or emptied.
#
# Settings applied to every repository:
#   - IMMUTABLE image tags  (a tag, once pushed, can never point to different content)
#   - scan on push          (basic scanning; Amazon Inspector enhanced scanning optional)
#   - AES256 encryption at rest
#   - lifecycle policy      (aws/ecr/lifecycle-policy.json)
#   - Project tag           (lets cleanup.sh find ONLY project resources)
#
# Usage: AWS_REGION=ap-south-1 scripts/create-ecr-repositories.sh [--validate-only]
# =====================================================================================
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "${SCRIPT_DIR}")"
LIFECYCLE_POLICY="${PROJECT_ROOT}/aws/ecr/lifecycle-policy.json"
REPOSITORIES=(banking/customer-api banking/account-api banking/transaction-api banking/frontend)
VALIDATE_ONLY=false
[[ "${1:-}" == "--validate-only" ]] && VALIDATE_ONLY=true

: "${AWS_REGION:?Set AWS_REGION, e.g. export AWS_REGION=ap-south-1}"
export AWS_DEFAULT_REGION="${AWS_REGION}"
AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
python3 -m json.tool "${LIFECYCLE_POLICY}" >/dev/null

echo "Registry: ${REGISTRY}"
status=0
for repo in "${REPOSITORIES[@]}"; do
  if aws ecr describe-repositories --repository-names "${repo}" >/dev/null 2>&1; then
    echo "[exists ] ${repo}"
  elif [[ "${VALIDATE_ONLY}" == true ]]; then
    echo "[MISSING] ${repo}"; status=1; continue
  else
    aws ecr create-repository --repository-name "${repo}" \
      --image-tag-mutability IMMUTABLE \
      --image-scanning-configuration scanOnPush=true \
      --encryption-configuration encryptionType=AES256 \
      --tags Key=Project,Value=banking-training Key=ManagedBy,Value=techvantage-workshop >/dev/null
    echo "[created] ${repo}"
  fi

  if [[ "${VALIDATE_ONLY}" == false ]]; then
    aws ecr put-image-tag-mutability --repository-name "${repo}" --image-tag-mutability IMMUTABLE >/dev/null
    aws ecr put-image-scanning-configuration --repository-name "${repo}" \
      --image-scanning-configuration scanOnPush=true >/dev/null
    aws ecr put-lifecycle-policy --repository-name "${repo}" \
      --lifecycle-policy-text "file://${LIFECYCLE_POLICY}" >/dev/null
  fi

  read -r mutability scan <<<"$(aws ecr describe-repositories --repository-names "${repo}" \
    --query 'repositories[0].[imageTagMutability,imageScanningConfiguration.scanOnPush]' --output text)"
  printf '          tags=%s scanOnPush=%s uri=%s/%s\n' "${mutability}" "${scan}" "${REGISTRY}" "${repo}"
  if [[ "${mutability}" != "IMMUTABLE" ]]; then
    echo "          WARNING: tags are mutable"; status=1
  fi
done

echo
echo "Login test (does not push anything):"
echo "  aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${REGISTRY}"
exit "${status}"
