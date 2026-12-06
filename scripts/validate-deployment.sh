#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - validate the complete DEV deployment (read-only).
#
# For every component: Helm release deployed, rollout complete, Pods Ready, Service has
# endpoints, image comes from ECR with an immutable tag. Then checks service-to-service
# Kubernetes DNS from INSIDE the Pods (account->customer, transaction->account, frontend->all).
#
# Usage: scripts/validate-deployment.sh [--namespace banking-dev]
# =====================================================================================
set -uo pipefail

NAMESPACE="banking-dev"
[[ "${1:-}" == "--namespace" ]] && NAMESPACE="$2"
APPS=(customer-api account-api transaction-api frontend)
FAIL=0
ok()  { printf '  [ OK ] %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; FAIL=$((FAIL + 1)); }

for app in "${APPS[@]}"; do
  echo "== ${app}"
  STATUS="$(helm status "${app}" -n "${NAMESPACE}" -o json 2>/dev/null | jq -r '.info.status // "missing"')"
  REV="$(helm status "${app}" -n "${NAMESPACE}" -o json 2>/dev/null | jq -r '.version // "-"')"
  [[ "${STATUS}" == "deployed" ]] && ok "helm release status=${STATUS} revision=${REV}" || { bad "helm release status=${STATUS}"; continue; }

  kubectl -n "${NAMESPACE}" rollout status "deployment/${app}" --timeout=120s >/dev/null 2>&1 \
    && ok "rollout complete" || bad "rollout not complete"

  READY="$(kubectl -n "${NAMESPACE}" get deploy "${app}" -o jsonpath='{.status.readyReplicas}')"
  WANT="$(kubectl -n "${NAMESPACE}" get deploy "${app}" -o jsonpath='{.spec.replicas}')"
  [[ "${READY:-0}" -ge "${WANT:-1}" ]] && ok "ready replicas ${READY:-0}/${WANT}" || bad "ready replicas ${READY:-0}/${WANT}"

  EP="$(kubectl -n "${NAMESPACE}" get endpoints "${app}" -o jsonpath='{.subsets[*].addresses[*].ip}')"
  [[ -n "${EP}" ]] && ok "service endpoints: ${EP}" || bad "service ${app} has no ready endpoints"

  IMAGE="$(kubectl -n "${NAMESPACE}" get deploy "${app}" -o jsonpath='{.spec.template.spec.containers[0].image}')"
  if [[ "${IMAGE}" =~ \.dkr\.ecr\..*\.amazonaws\.com/banking/${app}:[0-9]+\.[0-9]+\.[0-9]+.*-[0-9]+-[0-9a-f]{7}$ ]]; then
    ok "image ${IMAGE##*/}"
  else
    bad "unexpected image reference ${IMAGE}"
  fi
  RESTARTS="$(kubectl -n "${NAMESPACE}" get pods -l "app.kubernetes.io/name=${app}" \
    -o jsonpath='{range .items[*]}{.status.containerStatuses[0].restartCount}{" "}{end}')"
  ok "container restarts: ${RESTARTS:-none}"
done

echo "== Service-to-service DNS (from inside the Pods; busybox wget is present in the alpine images)"
dns_check() {  # from-deployment url description
  if kubectl -n "${NAMESPACE}" exec "deploy/$1" -- wget -q -T 5 -O- "$2" 2>/dev/null | grep -q '"UP"\|"customerId"\|"accountId"'; then
    ok "$3"
  else
    bad "$3 (wget $2 from $1 failed)"
  fi
}
dns_check account-api     http://customer-api:8081/actuator/health/readiness    "account-api -> customer-api"
dns_check transaction-api http://account-api:8082/actuator/health/readiness     "transaction-api -> account-api"
dns_check frontend        http://127.0.0.1:8080/api/v1/customers/CUST000001     "frontend (NGINX) -> customer-api"
dns_check frontend        http://127.0.0.1:8080/api/v1/accounts/ACC000000001    "frontend (NGINX) -> account-api"

echo
[[ "${FAIL}" -eq 0 ]] && echo "DEPLOYMENT VALID" || echo "${FAIL} check(s) failed - see 17-DEPLOYMENT-VALIDATION.md"
[[ "${FAIL}" -eq 0 ]]
