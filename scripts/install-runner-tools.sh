#!/usr/bin/env bash
# =====================================================================================
# TechVantageSolutions Banking - prepare a SELF-HOSTED GitHub Actions runner
# (Ubuntu 22.04/24.04 or Amazon Linux 2023, x86_64). Run as root, once.
#
# GitHub-hosted runners (ubuntu-24.04) already contain everything the workflows need.
# A self-hosted runner inside the VPC is recommended when the EKS API endpoint or SonarQube
# are private. The workflows install Java/Node (setup-java/setup-node), kubectl and Helm
# (azure/setup-*) and run Trivy/Gitleaks through actions/containers, so the runner itself
# only needs: Docker (+ BuildKit), AWS CLI v2, git, jq, curl, unzip, gzip.
#
# Usage: sudo RUNNER_USER=runner scripts/install-runner-tools.sh
# Then register the runner (Settings > Actions > Runners > New self-hosted runner) with the
# label "banking-runner" and set repository variable BANKING_RUNNER=banking-runner.
# =====================================================================================
set -Eeuo pipefail

RUNNER_USER="${RUNNER_USER:-runner}"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

[[ "$(id -u)" -eq 0 ]] || { echo "Run as root (sudo)"; exit 1; }
[[ "$(uname -m)" == "x86_64" ]] || { echo "This script targets x86_64 runners"; exit 1; }
# shellcheck disable=SC1091
. /etc/os-release

have() { command -v "$1" >/dev/null 2>&1; }

echo "== OS packages and Docker"
case "${ID}" in
  ubuntu)
    apt-get update -y
    apt-get install -y git jq curl unzip gzip ca-certificates gnupg
    if ! have docker; then
      install -m 0755 -d /etc/apt/keyrings
      curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
      echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
        > /etc/apt/sources.list.d/docker.list
      apt-get update -y
      apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin
    fi
    ;;
  amzn)
    dnf install -y git jq unzip tar gzip docker
    dnf install -y curl-minimal || true
    ;;
  *) echo "Unsupported OS ${ID}"; exit 1 ;;
esac
systemctl enable --now docker
if id "${RUNNER_USER}" >/dev/null 2>&1; then usermod -aG docker "${RUNNER_USER}"; fi

echo "== AWS CLI v2"
if ! have aws || ! aws --version 2>&1 | grep -q 'aws-cli/2'; then
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "${TMP}/awscliv2.zip"
  unzip -q "${TMP}/awscliv2.zip" -d "${TMP}" && "${TMP}/aws/install" --update
fi

echo "== Installed versions"
docker --version; aws --version; git --version; jq --version
echo "Done. Restart the runner service so the docker group membership takes effect."
