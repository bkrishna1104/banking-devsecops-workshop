#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - publish the project as FIVE separate GitHub repositories
#
#   banking-customer-api, banking-account-api, banking-transaction-api, banking-frontend
#   banking-devsecops-workshop  (everything else: docs, labs, diagrams, aws/, scripts/, validation/)
#
# Each service folder becomes the ROOT of its own repository, so its .github/workflows run.
# Repositories that do not exist are created (private by default) with the GitHub CLI.
# Existing repositories are pushed to only if they are empty; otherwise the script stops for
# that repository unless --force-branch <name> is given (pushes to that branch instead of main).
#
# Usage:
#   gh auth login                                  # once, with a user that can create repos
#   scripts/push-to-github.sh --owner <user-or-org> [--public] [--force-branch import]
# =====================================================================================
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OWNER=""
VISIBILITY="--private"
BRANCH="main"
FORCE_BRANCH=""
SERVICES=(banking-customer-api banking-account-api banking-transaction-api banking-frontend)
WORKSHOP_REPO="banking-devsecops-workshop"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --owner) OWNER="$2"; shift 2 ;;
    --public) VISIBILITY="--public"; shift ;;
    --force-branch) FORCE_BRANCH="$2"; shift 2 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Unknown option $1" >&2; exit 2 ;;
  esac
done
[[ -n "${OWNER}" ]] || { echo "--owner is required"; exit 2; }
command -v gh >/dev/null || { echo "GitHub CLI (gh) is required: https://cli.github.com"; exit 2; }
gh auth status >/dev/null 2>&1 || { echo "Run 'gh auth login' first"; exit 2; }

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT

publish() {  # <repo-name> <source-dir> [exclude...]
  local name="$1" src="$2"; shift 2
  local dir="${WORK}/${name}" target="${BRANCH}"
  mkdir -p "${dir}"
  local excludes=(--exclude node_modules --exclude dist --exclude coverage --exclude reports --exclude .npm-cache --exclude target)
  for e in "$@"; do excludes+=(--exclude "$e"); done
  tar -C "${src}" "${excludes[@]}" -cf - . | tar -C "${dir}" -xf -

  if gh repo view "${OWNER}/${name}" >/dev/null 2>&1; then
    if [[ "$(gh api "repos/${OWNER}/${name}" --jq .size)" != "0" ]]; then
      if [[ -z "${FORCE_BRANCH}" ]]; then
        echo "SKIP ${OWNER}/${name}: repository is not empty (use --force-branch <name> to push to a new branch)"
        return 0
      fi
      target="${FORCE_BRANCH}"
    fi
  else
    gh repo create "${OWNER}/${name}" "${VISIBILITY}" \
      --description "TechVantageSolutions banking DevSecOps training - ${name}" >/dev/null
    echo "created ${OWNER}/${name}"
  fi

  (
    cd "${dir}"
    git init -q -b "${target}"
    git add .
    git -c user.name="${GIT_AUTHOR_NAME:-TechVantageSolutions}" -c user.email="${GIT_AUTHOR_EMAIL:-training@example.com}" \
      commit -q -m "Initial import: TechVantageSolutions banking DevSecOps (GitHub Actions edition)"
    git remote add origin "https://github.com/${OWNER}/${name}.git"
    gh auth setup-git >/dev/null 2>&1 || true
    git push -q -u origin "${target}"
  )
  echo "pushed  ${OWNER}/${name} (${target})  https://github.com/${OWNER}/${name}"
}

for svc in "${SERVICES[@]}"; do
  publish "${svc}" "${ROOT}/${svc}"
done
publish "${WORKSHOP_REPO}" "${ROOT}" "${SERVICES[@]}"

echo
echo "Next: configure variables, SONAR_TOKEN and environment 'dev' (QUICKSTART section 5),"
echo "and run aws/iam/setup-github-oidc.sh with GITHUB_ORG=${OWNER} so the OIDC trust matches these repositories."
