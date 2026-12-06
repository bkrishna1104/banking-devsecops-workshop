#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - smoke test ALL components (wrapper).
# Runs each repository's scripts/smoke-test.sh in dependency order through kubectl
# port-forward (default) or against a local docker-compose stack (--local).
#
# Usage:
#   scripts/smoke-test.sh                 # Kubernetes, namespace banking-dev
#   scripts/smoke-test.sh --namespace x   # other namespace
#   scripts/smoke-test.sh --local         # docker compose on localhost (ports 8081-8083, 8080)
# =====================================================================================
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NAMESPACE="banking-dev"
LOCAL=false
while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace) NAMESPACE="$2"; shift 2 ;;
    --local) LOCAL=true; shift ;;
    *) echo "Unknown option $1" >&2; exit 2 ;;
  esac
done

declare -A REPO=( [customer-api]=banking-customer-api [account-api]=banking-account-api
                  [transaction-api]=banking-transaction-api [frontend]=banking-frontend )
declare -A LOCAL_URL=( [customer-api]=http://localhost:8081 [account-api]=http://localhost:8082
                       [transaction-api]=http://localhost:8083 [frontend]=http://localhost:8080 )
FAILED=()
for app in customer-api account-api transaction-api frontend; do
  script="${ROOT}/${REPO[$app]}/scripts/smoke-test.sh"
  args=(--app "${app}" --namespace "${NAMESPACE}")
  [[ "${LOCAL}" == true ]] && args+=(--base-url "${LOCAL_URL[$app]}")
  if ! bash "${script}" "${args[@]}"; then
    FAILED+=("${app}")
  fi
  echo
done

if (( ${#FAILED[@]} > 0 )); then
  echo "SMOKE TEST FAILED for: ${FAILED[*]}"
  exit 1
fi
echo "ALL COMPONENTS PASSED THE SMOKE TEST"
