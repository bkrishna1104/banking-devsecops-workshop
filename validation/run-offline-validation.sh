#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - OFFLINE validation suite
#
# Re-runs every check that does not need Maven Central, Docker Hub, AWS or a cluster.
# Use it when real tools (helm, docker, GitHub) are not available; the authoritative checks
# are still the real ones listed in VALIDATION-REPORT.md (mvn test, helm lint, docker build...).
#
# Requires: python3 (+ pip: pyyaml yamllint shellcheck-py crossplane kubernetes-validate actionlint-py check-jsonschema),
#           go >= 1.22, node >= 20, and pip packages actionlint-py, check-jsonschema.
# Usage   : validation/run-offline-validation.sh
# =====================================================================================
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"
step() { printf '\n==== %s\n' "$*"; }

step "1. Frontend: lint, unit tests with coverage, production build"
(cd banking-frontend && npm ci --no-audit --no-fund && npm run lint && npm run test:ci && npm run build)

step "2. Shell scripts: shellcheck (warning level)"
find . -name '*.sh' -not -path '*/node_modules/*' -print0 | xargs -0 shellcheck -S warning -x

step "3. YAML syntax: yamllint (Helm templates excluded - they are Go templates, not YAML)"
mapfile -t CHART_YAML < <(find . \( -path '*/helm/*/values*.yaml' -o -path '*/helm/*/Chart.yaml' \) -not -path '*/node_modules/*')
yamllint -d '{extends: relaxed, rules: {line-length: {max: 160}}}' \
  docker-compose.yml aws/eks-access/*.yaml "${CHART_YAML[@]}"

step "4. JSON syntax: IAM / ECR policies"
for f in aws/iam/*.json aws/ecr/*.json; do python3 -m json.tool "$f" >/dev/null && echo "ok $f"; done

step "5. Helm charts: render with Go text/template renderer + Kubernetes schema validation"
(cd validation/helm-renderer && GOFLAGS=-mod=mod go build -o /tmp/helmrender-bin .)
python3 validation/validate_charts.py

step "6. GitHub Actions workflows: actionlint (incl. shellcheck of every run step) + JSON schema + drift check"
for repo in banking-customer-api banking-account-api banking-transaction-api banking-frontend; do
  (cd "${repo}" && actionlint .github/workflows/*.yml && echo "actionlint ok: ${repo}")
done
check-jsonschema --builtin-schema vendor.github-workflows banking-*/.github/workflows/*.yml
python3 validation/check_workflow_drift.py "${ROOT}"

step "7. Hard-coded credential scan"
python3 validation/scan_secrets.py "${ROOT}"

echo; echo "OFFLINE VALIDATION COMPLETE"
