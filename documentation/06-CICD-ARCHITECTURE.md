# 06 - CI/CD Architecture (GitHub Actions)

Diagrams: [4 - pipeline](../architecture/04-github-actions-cicd-pipeline.mmd), [11 - security gates](../architecture/11-devsecops-security-gates.mmd), [12 - end to end](../architecture/12-end-to-end-commit-to-deployment.mmd).

Each repository contains two workflows:

| Workflow | File | Trigger |
|---|---|---|
| CI/CD | `.github/workflows/ci-cd.yml` | push to `main` (build + deploy), pull request to `main` (build + gates only), manual `workflow_dispatch` with inputs |
| Manual rollback | `.github/workflows/rollback.yml` | manual `workflow_dispatch` (revision, reason) |

## Jobs and the 22 pipeline steps

| # | Step | Job | Implementation | Blocks deployment on failure? |
|---:|---|---|---|---|
| 1 | Prepare workspace | build-and-scan | reports dir, runner/Docker info | yes |
| 2 | Checkout + build identity | build-and-scan | `actions/checkout` (full history), `setup-java`/`setup-node` (dependency cache), version, immutable tag | yes |
| 3 | Build | build-and-scan | `mvn package` / `npm ci && lint && build` (retry 2) | yes |
| 4 | Unit tests | build-and-scan | `mvn test` / `vitest` with `continue-on-error` | yes (enforced in 5) |
| 5 | Publish test reports | build-and-scan | `mikepenz/action-junit-report` (check run), coverage artifact, then enforce | yes |
| 6 | SonarQube analysis | build-and-scan | sonar-maven-plugin / `SonarSource/sonarqube-scan-action` | yes |
| 7 | Quality gate | build-and-scan | `SonarSource/sonarqube-quality-gate-action` (polls the server, no webhook needed) | yes |
| 8 | Secret scan | build-and-scan | Gitleaks container, redacted JSON report | yes |
| 9 | Trivy filesystem scan | build-and-scan | `aquasecurity/trivy-action`: full report + gate | yes |
| 10 | Docker build | build-and-scan | BuildKit multi-stage, OCI labels, run URL label | yes |
| 11 | Tag image | build-and-scan | `git-<sha>` traceability tag | yes |
| 12 | Trivy image scan | build-and-scan | full report + gate; then image handed to deploy job as artifact | yes |
| 13 | AWS authentication | deploy | `aws-actions/configure-aws-credentials` with **GitHub OIDC** (no keys) | deploy steps only |
| 14 | ECR login | deploy | repository check + `aws-actions/amazon-ecr-login` | " |
| 15 | Push image to ECR | deploy | push (retry 3; skipped if the immutable tag already exists from a job re-run), digest | " |
| 16 | EKS authentication | deploy | `setup-kubectl`, `setup-helm`, temporary kubeconfig in `$RUNNER_TEMP`, RBAC self-check | " |
| 17 | Helm deploy | deploy | lint, template, `upgrade --install --wait` | triggers rollback |
| 18 | Rollout validation | deploy | rollout status, image match, ready replicas, endpoints | triggers rollback |
| 19 | Smoke test | deploy | port-forward + functional checks (+ optional `helm test`) | triggers rollback |
| 20 | Rollback | deploy | step with `if: failure() && DEPLOY_STARTED && ROLLBACK_ON_FAILURE` -> `helm rollback` | - |
| 21 | Notification | notify | `if: always()` job: job summary table + optional Slack webhook | - |
| 22 | Cleanup | every job | `if: always()` step: docker logout, delete kubeconfig/image archive/local images | - |

The **deploy** job runs only for pushes to `main` or manual runs with `deploy: true`. Pull requests never receive cloud credentials.

## Workflow controls (GitHub Actions equivalents of enterprise pipeline controls)

| Control | Implementation |
|---|---|
| Environment variables at the top | workflow-level `env:` (service, port, ECR repo, namespace, chart, region, cluster, tool versions) |
| Parameterised runs | `workflow_dispatch.inputs`: deploy, trivy_fail_severity, run_helm_test, rollback_on_failure, failure_simulation |
| Secrets | GitHub **secrets** (`SONAR_TOKEN` repo-level, `AWS_DEPLOY_ROLE_ARN` environment-level) and **variables** (region, cluster, Sonar URL, runner label) |
| Short-lived cloud credentials | OIDC: `permissions: id-token: write` only in the deploy job; role trust limited to `repo:<org>/<repo>:environment:dev` |
| Least-privilege `GITHUB_TOKEN` | top-level `permissions: contents: read`; `checks: write` only where test results are published |
| Timeouts | `timeout-minutes` per job (45 / 30 / 5) and step (quality gate 10); Helm `--timeout 6m`; rollout `300s` |
| Retention | artifacts: image 1 day, coverage 14 days, security reports 30 days; run log retention set in repo settings |
| Concurrent deployment protection | deploy job `concurrency: banking-dev-<app>` (cancel-in-progress false) shared with `rollback.yml` |
| Superseded PR runs | workflow `concurrency` per ref, cancels only pull-request runs |
| Retry for transient failures | shell retry loops around dependency install and `docker push`; "Re-run failed jobs" in the UI |
| Shell error handling | `defaults.run.shell: bash --noprofile --norc -euo pipefail {0}` |
| Post-build actions | `if: always()` / `if: failure()` steps and the `notify` job |
| Test result publication | check run with annotations per failed test |
| Security report archiving | artifact `security-reports-<app>` (gitleaks JSON, Trivy fs/image reports) |
| Immutable tags | `<version>-<run_number>-<sha7>`; ECR `IMMUTABLE`; regex guard |
| Commit / run identification | job summary, image tag, OCI labels (revision, run URL), ConfigMap build values, Helm `--description` |
| Approval / protection (optional) | GitHub environment `dev`: required reviewers, wait timer, deployment branches = `main` |

## Failure semantics

- Failure in `build-and-scan`: the deploy job is skipped, nothing is pushed and nothing is deployed.
- Failure in deploy steps 17-19: `DEPLOY_STARTED=true`. With rollback enabled and a previous revision, step 20 rolls back. On a first install the release is left for diagnosis.
- **Re-run failed jobs** re-runs only the deploy job with the same image artifact and tag. The push step detects the existing immutable tag and continues.

## Classroom failure simulation (`failure_simulation` input)

| Value | Effect | Detected by |
|---|---|---|
| `bad-readiness-probe` | readiness path broken, Helm timeout 3 min | Helm `--wait` (step 17) |
| `empty-dataset` (backends) | `BANKING_DATA_ENABLED=false`: healthy Pods without data | smoke test (step 19) |

## Runners

`runs-on: ${{ vars.BANKING_RUNNER || 'ubuntu-24.04' }}`. GitHub-hosted runners work when the EKS API endpoint and SonarQube are reachable from the internet (restrict them with IP allow-lists). For private endpoints, register a **self-hosted runner inside the VPC** (`scripts/install-runner-tools.sh`) and set the variable `BANKING_RUNNER` to its label.
