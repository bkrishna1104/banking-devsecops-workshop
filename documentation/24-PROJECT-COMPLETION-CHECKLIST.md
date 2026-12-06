# 24 - Project Completion Checklist

Tick each item in **your** environment. Items verified while this package was produced are listed in `VALIDATION-REPORT.md`. Everything that needs Maven Central, Docker Hub, AWS, GitHub Actions or the cluster must be executed by you.

## Code and build

- [ ] `mvn -B verify` passes in banking-customer-api, banking-account-api, banking-transaction-api
- [ ] `npm ci && npm run lint && npm run test:ci && npm run build` passes in banking-frontend
- [ ] `docker build` succeeds for all four repositories; images run as UID 10001 / 101
- [ ] `docker compose up --build` + `scripts/smoke-test.sh --local` pass (optional local check)

## Security gates

- [ ] SonarQube projects exist for all four services; quality gate Passed
- [ ] Gitleaks finds no leaks; a planted fake key is detected (Lab 16)
- [ ] Trivy fs and image scans pass at `CRITICAL`; reports archived per build

## AWS

- [ ] Four ECR repositories: IMMUTABLE, scanOnPush, lifecycle policy (`create-ecr-repositories.sh --validate-only`)
- [ ] Deploy role `banking-gha-deployer` exists with only ECR + DescribeCluster permissions; trust limited to the four repos' environment `dev`
- [ ] Access entry for the deploy role, no access policies associated
- [ ] Worker node role can pull from ECR

## Kubernetes

- [ ] Namespace banking-dev with Pod Security `restricted`
- [ ] CI/CD RBAC confined to banking-dev (`can-i` yes in banking-dev / no in default)
- [ ] `helm lint` + `helm template` clean for all four charts
- [ ] Four releases `deployed`; `scripts/validate-deployment.sh` prints DEPLOYMENT VALID
- [ ] Optional features render and deploy when enabled (HPA, PDB, NetworkPolicy)

## Workflows

- [ ] All four ci-cd.yml workflows green end to end (build-and-scan, deploy, notify)
- [ ] `python3 validation/check_workflow_drift.py .` exits 0; `actionlint` clean in all repos
- [ ] Inputs work (`deploy: false` skips the deploy job); pull requests never run the deploy job
- [ ] Concurrent deployments are serialised (concurrency group `banking-dev-<app>`)
- [ ] Merge to main triggers deploy; branch protection requires "Build, test and security gates"
- [ ] FAILURE_SIMULATION=empty-dataset and bad-readiness-probe both roll back automatically
- [ ] rollback.yml executed and verified

## Training material

- [ ] 41 labs dry-run by the instructor with timings noted
- [ ] Troubleshooting LIVE scenarios rehearsed (6, 7, 8, 19, 20, 21)
- [ ] Student access (GitHub team, read-only kube group) tested with a student account
- [ ] Cleanup procedure rehearsed in a scratch namespace

## Sign-off

| Role | Name | Date |
|---|---|---|
| Instructor | | |
| Platform/cluster owner | | |
| Security reviewer | | |
