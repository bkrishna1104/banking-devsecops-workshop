#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - EKS access for the GitHub Actions deploy role (run ONCE by a cluster administrator)
#
#   1. EKS access entry : IAM role banking-gha-deployer -> Kubernetes group banking-cicd-deployers
#                         (no EKS access policy is associated => NO cluster-wide permissions)
#   2. Namespace        : banking-dev (Pod Security "restricted")
#   3. Kubernetes RBAC  : namespace-scoped Role + RoleBinding for that group
#
# Requires the cluster authenticationMode to be API or API_AND_CONFIG_MAP. For CONFIG_MAP-only
# clusters use aws-auth-configmap-snippet.yaml instead of step 1.
#
# Usage: AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks aws/eks-access/setup-eks-access.sh [--dry-run]
# =====================================================================================
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=false
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=true

: "${AWS_REGION:?Set AWS_REGION}"
: "${EKS_CLUSTER_NAME:?Set EKS_CLUSTER_NAME}"
DEPLOY_ROLE_NAME="${DEPLOY_ROLE_NAME:-banking-gha-deployer}"
K8S_GROUP="banking-cicd-deployers"
AWS_ACCOUNT_ID="${AWS_ACCOUNT_ID:-$(aws sts get-caller-identity --query Account --output text)}"
ROLE_ARN="arn:aws:iam::${AWS_ACCOUNT_ID}:role/${DEPLOY_ROLE_NAME}"

run() { echo "+ $*"; [[ "${DRY_RUN}" == true ]] || "$@"; }

MODE=$(aws eks describe-cluster --name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
  --query 'cluster.accessConfig.authenticationMode' --output text)
echo "Cluster ${EKS_CLUSTER_NAME} authenticationMode: ${MODE}"

if [[ "${MODE}" == "CONFIG_MAP" ]]; then
  echo "Access entries are not enabled. Either switch to API_AND_CONFIG_MAP:"
  echo "  aws eks update-cluster-config --name ${EKS_CLUSTER_NAME} --access-config authenticationMode=API_AND_CONFIG_MAP"
  echo "or merge ${SCRIPT_DIR}/aws-auth-configmap-snippet.yaml into kube-system/aws-auth."
else
  if aws eks describe-access-entry --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
       --principal-arn "${ROLE_ARN}" >/dev/null 2>&1; then
    run aws eks update-access-entry --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
      --principal-arn "${ROLE_ARN}" --kubernetes-groups "${K8S_GROUP}"
  else
    run aws eks create-access-entry --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
      --principal-arn "${ROLE_ARN}" --type STANDARD --kubernetes-groups "${K8S_GROUP}" \
      --tags Project=banking-training
  fi
fi

run kubectl apply -f "${SCRIPT_DIR}/namespace.yaml"
run kubectl apply -f "${SCRIPT_DIR}/cicd-deployer-rbac.yaml"

echo
echo "Verify (impersonating the group as a cluster admin):"
echo "  kubectl auth can-i create deployments -n banking-dev --as=cicd-check --as-group=${K8S_GROUP}   # yes"
echo "  kubectl auth can-i create deployments -n default     --as=cicd-check --as-group=${K8S_GROUP}   # no"
echo "  kubectl auth can-i '*' '*' --all-namespaces          --as=cicd-check --as-group=${K8S_GROUP}   # no"
