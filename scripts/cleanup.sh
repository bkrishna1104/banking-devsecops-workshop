#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - cleanup of PROJECT-SPECIFIC resources only.
#
# NEVER touches: the EKS cluster, node groups/worker nodes, VPC, subnets, security groups,
# GitHub repositories/runners, SonarQube, or any namespace other than the project namespace.
#
# Default (no flags) : uninstall the 4 Helm releases in banking-dev.
# --delete-namespace : also delete namespace banking-dev (and the RBAC inside it)
# --delete-ecr       : also delete the 4 ECR repositories INCLUDING ALL IMAGES
# --delete-access    : also delete the EKS access entry of banking-gha-deployer
# --local            : also stop docker compose and remove local banking images
# --yes              : do not ask for confirmation
#
# Usage: AWS_REGION=... EKS_CLUSTER_NAME=... scripts/cleanup.sh [flags]
# =====================================================================================
set -Eeuo pipefail

NAMESPACE="${NAMESPACE:-banking-dev}"
RELEASES=(frontend transaction-api account-api customer-api)   # reverse dependency order
REPOSITORIES=(banking/customer-api banking/account-api banking/transaction-api banking/frontend)
DEL_NS=false; DEL_ECR=false; DEL_ACCESS=false; LOCAL=false; YES=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --delete-namespace) DEL_NS=true ;;
    --delete-ecr) DEL_ECR=true ;;
    --delete-access) DEL_ACCESS=true ;;
    --local) LOCAL=true ;;
    --yes) YES=true ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "Unknown option $1" >&2; exit 2 ;;
  esac
  shift
done

# Safety guard: refuse to operate on shared/system namespaces.
case "${NAMESPACE}" in
  default|kube-system|kube-public|kube-node-lease|amazon-*|aws-*)
    echo "Refusing to clean protected namespace '${NAMESPACE}'"; exit 1 ;;
esac
[[ "${NAMESPACE}" == banking-* ]] || { echo "Namespace must start with 'banking-' (got ${NAMESPACE})"; exit 1; }

echo "This will remove from namespace ${NAMESPACE}: Helm releases ${RELEASES[*]}"
[[ "${DEL_NS}" == true ]]     && echo "  + namespace ${NAMESPACE}"
[[ "${DEL_ECR}" == true ]]    && echo "  + ECR repositories (and ALL images): ${REPOSITORIES[*]}"
[[ "${DEL_ACCESS}" == true ]] && echo "  + EKS access entry for banking-gha-deployer"
[[ "${LOCAL}" == true ]]      && echo "  + local docker compose stack and images"
echo "The EKS cluster, nodes, VPC and shared services are NOT touched."
if [[ "${YES}" != true ]]; then
  read -r -p "Type 'cleanup' to continue: " answer
  [[ "${answer}" == "cleanup" ]] || { echo "Aborted"; exit 1; }
fi

if kubectl get namespace "${NAMESPACE}" >/dev/null 2>&1; then
  for rel in "${RELEASES[@]}"; do
    if helm status "${rel}" -n "${NAMESPACE}" >/dev/null 2>&1; then
      helm uninstall "${rel}" -n "${NAMESPACE}" --wait --timeout 3m && echo "uninstalled ${rel}"
    else
      echo "release ${rel} not present"
    fi
  done
  # Leftover Helm test Pods (hook-delete-policy normally removes them)
  kubectl -n "${NAMESPACE}" delete pod -l techvantage.io/helm-test=true --ignore-not-found
  if [[ "${DEL_NS}" == true ]]; then
    kubectl delete namespace "${NAMESPACE}" --wait=true --timeout=180s
  fi
fi

if [[ "${DEL_ECR}" == true ]]; then
  : "${AWS_REGION:?Set AWS_REGION to delete ECR repositories}"
  for repo in "${REPOSITORIES[@]}"; do
    TAG="$(aws ecr list-tags-for-resource --region "${AWS_REGION}" \
      --resource-arn "$(aws ecr describe-repositories --region "${AWS_REGION}" --repository-names "${repo}" \
      --query 'repositories[0].repositoryArn' --output text 2>/dev/null)" \
      --query "tags[?Key=='Project'].Value | [0]" --output text 2>/dev/null || true)"
    if [[ "${TAG}" != "banking-training" ]]; then
      echo "skip ${repo}: missing or not tagged Project=banking-training"; continue
    fi
    aws ecr delete-repository --region "${AWS_REGION}" --repository-name "${repo}" --force >/dev/null
    echo "deleted ECR repository ${repo}"
  done
fi

if [[ "${DEL_ACCESS}" == true ]]; then
  : "${AWS_REGION:?Set AWS_REGION}"; : "${EKS_CLUSTER_NAME:?Set EKS_CLUSTER_NAME}"
  ACCOUNT="$(aws sts get-caller-identity --query Account --output text)"
  aws eks delete-access-entry --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
    --principal-arn "arn:aws:iam::${ACCOUNT}:role/banking-gha-deployer" \
    && echo "deleted access entry" || echo "access entry not present"
fi

if [[ "${LOCAL}" == true ]]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  docker compose -f "${ROOT}/docker-compose.yml" down --remove-orphans || true
  docker images --format '{{.Repository}}:{{.Tag}}' \
    | grep -E '^(banking/|customer-api:|account-api:|transaction-api:|frontend:)' \
    | xargs -r docker image rm -f || true
fi

echo "Cleanup complete. IAM role banking-gha-deployer is kept (delete manually if no longer needed:"
echo "  aws iam delete-role-policy --role-name banking-gha-deployer --policy-name banking-ecr-eks-deploy"
echo "  aws iam delete-role --role-name banking-gha-deployer)"
