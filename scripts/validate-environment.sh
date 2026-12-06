#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - deep validation of the EXISTING shared infrastructure the
# workshop depends on (read-only). Complements preflight-check.sh (which focuses on tools).
#
#   - EKS: version, endpoint access, authentication mode, node groups, CoreDNS health
#   - Worker nodes can pull from ECR (node role has an ECR read policy)
#   - Namespace Pod Security labels, CI/CD RBAC objects, access entry for the deployer role
#   - ECR repository settings (immutability, scan on push, lifecycle policy)
#
# Usage: AWS_REGION=... EKS_CLUSTER_NAME=... scripts/validate-environment.sh
# =====================================================================================
set -uo pipefail

: "${AWS_REGION:?Set AWS_REGION}"
: "${EKS_CLUSTER_NAME:?Set EKS_CLUSTER_NAME}"
NAMESPACE="${NAMESPACE:-banking-dev}"
DEPLOY_ROLE_NAME="${DEPLOY_ROLE_NAME:-banking-gha-deployer}"
FAIL=0
section() { printf '\n== %s\n' "$*"; }
fail()    { printf '  [FAIL] %s\n' "$*"; FAIL=$((FAIL + 1)); }
info()    { printf '  %s\n' "$*"; }

ACCOUNT="$(aws sts get-caller-identity --query Account --output text)" || { echo "AWS credentials not working"; exit 1; }

section "EKS cluster ${EKS_CLUSTER_NAME}"
aws eks describe-cluster --name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
  --query 'cluster.{status:status,version:version,authMode:accessConfig.authenticationMode,public:resourcesVpcConfig.endpointPublicAccess,private:resourcesVpcConfig.endpointPrivateAccess}' \
  --output table || fail "describe-cluster failed"

section "Node groups and ECR pull permission"
for ng in $(aws eks list-nodegroups --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" --query 'nodegroups[]' --output text); do
  ROLE_ARN="$(aws eks describe-nodegroup --cluster-name "${EKS_CLUSTER_NAME}" --nodegroup-name "${ng}" \
    --region "${AWS_REGION}" --query nodegroup.nodeRole --output text)"
  ROLE_NAME="${ROLE_ARN##*/}"
  if aws iam list-attached-role-policies --role-name "${ROLE_NAME}" --query 'AttachedPolicies[].PolicyName' --output text \
       | grep -Eq 'AmazonEC2ContainerRegistryReadOnly|AmazonEC2ContainerRegistryPullOnly'; then
    info "[ OK ] nodegroup ${ng}: role ${ROLE_NAME} can pull from ECR"
  else
    fail "nodegroup ${ng}: role ${ROLE_NAME} has no ECR read policy (ImagePullBackOff risk)"
  fi
done

section "Cluster DNS (CoreDNS)"
kubectl -n kube-system get deployment coredns -o jsonpath='{.status.readyReplicas}/{.status.replicas} ready{"\n"}' \
  || fail "CoreDNS deployment not readable"

section "Namespace ${NAMESPACE}"
kubectl get namespace "${NAMESPACE}" --show-labels || fail "namespace ${NAMESPACE} missing"
kubectl -n "${NAMESPACE}" get role,rolebinding -l app.kubernetes.io/part-of=banking-operations-portal \
  || fail "CI/CD RBAC objects missing (aws/eks-access/cicd-deployer-rbac.yaml)"
kubectl auth can-i create deployments -n "${NAMESPACE}" --as=preflight --as-group=banking-cicd-deployers >/dev/null 2>&1 \
  && info "[ OK ] group banking-cicd-deployers can deploy to ${NAMESPACE}" \
  || fail "group banking-cicd-deployers cannot deploy (or you lack impersonation rights)"
if kubectl auth can-i create deployments -n default --as=preflight --as-group=banking-cicd-deployers >/dev/null 2>&1; then
  fail "group banking-cicd-deployers can deploy OUTSIDE ${NAMESPACE} - RBAC too broad"
else
  info "[ OK ] deployer group is confined to ${NAMESPACE}"
fi

section "EKS access entry for ${DEPLOY_ROLE_NAME}"
aws eks describe-access-entry --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
  --principal-arn "arn:aws:iam::${ACCOUNT}:role/${DEPLOY_ROLE_NAME}" \
  --query 'accessEntry.{groups:kubernetesGroups,type:type}' --output table \
  || info "[WARN] no access entry (fine if the cluster uses the aws-auth ConfigMap)"
POLICIES="$(aws eks list-associated-access-policies --cluster-name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" \
  --principal-arn "arn:aws:iam::${ACCOUNT}:role/${DEPLOY_ROLE_NAME}" --query 'associatedAccessPolicies[].policyArn' --output text 2>/dev/null)"
if grep -q "ClusterAdmin" <<<"${POLICIES}"; then fail "deployer role has AmazonEKSClusterAdminPolicy - remove it"; fi

section "ECR repositories"
bash "$(dirname "$0")/create-ecr-repositories.sh" --validate-only || fail "ECR validation reported problems"

printf '\nResult: %s\n' "$([[ ${FAIL} -eq 0 ]] && echo 'environment OK' || echo "${FAIL} problem(s) found")"
[[ "${FAIL}" -eq 0 ]]
