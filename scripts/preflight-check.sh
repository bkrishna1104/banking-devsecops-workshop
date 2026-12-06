#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - pre-flight check (run on a self-hosted runner AND on the
# instructor workstation before the workshop). Read-only: changes nothing.
#
# Checks: required CLIs and minimum versions, Docker daemon, AWS identity, EKS cluster,
# kubectl access to banking-dev, ECR repositories, optional SonarQube reachability.
#
# Usage: AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks scripts/preflight-check.sh [--local-only]
#   --local-only  skip all AWS/Kubernetes checks (laptop without cloud access)
# =====================================================================================
set -uo pipefail

LOCAL_ONLY=false
[[ "${1:-}" == "--local-only" ]] && LOCAL_ONLY=true
NAMESPACE="${NAMESPACE:-banking-dev}"
PASS=0; WARN=0; FAIL=0

ok()   { printf '  [ OK ] %s\n' "$*"; PASS=$((PASS + 1)); }
warn() { printf '  [WARN] %s\n' "$*"; WARN=$((WARN + 1)); }
bad()  { printf '  [FAIL] %s\n' "$*"; FAIL=$((FAIL + 1)); }

# version_ge <actual> <minimum>
version_ge() { [[ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" == "$2" ]]; }

check_tool() {  # name, minimum version, command printing a version string
  local name="$1" min="$2" cmd="$3" out ver
  if ! command -v "${name}" >/dev/null 2>&1; then bad "${name} not installed (need >= ${min})"; return; fi
  out="$(eval "${cmd}" 2>&1 | head -3)"
  ver="$(grep -Eo '[0-9]+\.[0-9]+(\.[0-9]+)?' <<<"${out}" | head -1)"
  if [[ -z "${ver}" ]]; then warn "${name}: could not parse version from '${out}'"
  elif version_ge "${ver}" "${min}"; then ok "${name} ${ver} (>= ${min})"
  else bad "${name} ${ver} is older than ${min}"; fi
}

echo "== Tools"
check_tool git      2.30 "git --version"
check_tool java     21   "java -version"
check_tool mvn      3.9  "mvn -v"
check_tool node     20   "node --version"
check_tool npm      10   "npm --version"
check_tool docker   24   "docker version --format '{{.Client.Version}}'"
check_tool aws      2.13 "aws --version"
check_tool kubectl  1.28 "kubectl version --client=true"
check_tool helm     3.14 "helm version --short"
command -v trivy >/dev/null && ok "trivy present (optional locally)" || warn "trivy missing (optional: workflows use aquasecurity/trivy-action)"
command -v gitleaks >/dev/null && ok "gitleaks present (optional locally)" || warn "gitleaks missing (optional: workflows run the gitleaks container)"
command -v gh >/dev/null && ok "gh (GitHub CLI) present" || warn "gh missing (optional: used to set secrets/variables and trigger workflows)"
check_tool jq       1.6  "jq --version"
check_tool curl     7.71 "curl --version"

echo "== Docker"
if docker info >/dev/null 2>&1; then ok "Docker daemon reachable"
  docker buildx version >/dev/null 2>&1 && ok "BuildKit/buildx available" || warn "buildx not found; set DOCKER_BUILDKIT=1"
else bad "Docker daemon not reachable (is the user in the docker group?)"; fi

if [[ "${LOCAL_ONLY}" == false ]]; then
  echo "== AWS"
  if [[ -z "${AWS_REGION:-}" || -z "${EKS_CLUSTER_NAME:-}" ]]; then
    bad "export AWS_REGION and EKS_CLUSTER_NAME first"
  else
    if ID="$(aws sts get-caller-identity --query Arn --output text 2>&1)"; then ok "AWS identity: ${ID}"
    else bad "aws sts get-caller-identity failed: ${ID}"; fi
    STATUS="$(aws eks describe-cluster --name "${EKS_CLUSTER_NAME}" --region "${AWS_REGION}" --query cluster.status --output text 2>&1)"
    [[ "${STATUS}" == "ACTIVE" ]] && ok "EKS cluster ${EKS_CLUSTER_NAME} is ACTIVE" || bad "EKS cluster check: ${STATUS}"
    for repo in banking/customer-api banking/account-api banking/transaction-api banking/frontend; do
      if aws ecr describe-repositories --region "${AWS_REGION}" --repository-names "${repo}" >/dev/null 2>&1; then ok "ECR ${repo}"
      else warn "ECR ${repo} missing - run scripts/create-ecr-repositories.sh"; fi
    done

    echo "== Kubernetes"
    if kubectl get namespace "${NAMESPACE}" >/dev/null 2>&1; then ok "namespace ${NAMESPACE} exists"
    else warn "namespace ${NAMESPACE} not found (kubectl apply -f aws/eks-access/namespace.yaml)"; fi
    READY_NODES="$(kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"' | wc -l)"
    [[ "${READY_NODES}" -gt 0 ]] && ok "${READY_NODES} Ready worker node(s)" || bad "no Ready nodes visible"
    for verb in "create deployments" "create secrets" "create pods/portforward"; do
      # shellcheck disable=SC2086
      kubectl auth can-i ${verb} -n "${NAMESPACE}" >/dev/null 2>&1 && ok "can-i ${verb}" || warn "cannot ${verb} in ${NAMESPACE} with current identity"
    done
  fi

  if [[ -n "${SONAR_HOST_URL:-}" ]]; then
    echo "== SonarQube"
    if curl -fsS --max-time 10 "${SONAR_HOST_URL%/}/api/system/status" | grep -q '"status":"UP"'; then ok "SonarQube UP at ${SONAR_HOST_URL}"
    else bad "SonarQube not reachable/UP at ${SONAR_HOST_URL}"; fi
  fi
fi

echo
echo "Summary: ${PASS} ok, ${WARN} warnings, ${FAIL} failures"
[[ "${FAIL}" -eq 0 ]]
