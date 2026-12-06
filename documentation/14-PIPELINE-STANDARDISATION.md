# 14 - Pipeline Standardisation Across Four Workflows

Diagram: [5 - per-service workflow structure](../architecture/05-per-service-workflow-structure.mmd).

Each of the four repositories holds **complete, standalone workflows** (`ci-cd.yml`, `rollback.yml`). This document explains how the copies stay consistent, how a new service is onboarded and how changes are rolled out.

## Why standalone workflows

| Benefit | Explanation |
|---|---|
| Everything visible | The whole pipeline is readable in the service repository |
| No cross-repository dependency | No reusable-workflow repository or versioning to manage |
| Service autonomy | A team changes its own workflow in its own pull request |

| Cost | Mitigation used in this project |
|---|---|
| Duplication (about 490 lines x 4) | Generated from one reference; only documented variation points differ |
| Drift (a repo silently drops a gate) | `validation/check_workflow_drift.py` fails on any divergence; branch protection requires the gates |
| A fix must be applied 4 times | Change process below |

**Rule of thumb:** a handful of services is fine with standalone workflows and a drift check. For larger estates use **reusable workflows** (`on: workflow_call`, called with `uses: <org>/banking-workflows/.github/workflows/java.yml@v1`) or composite actions.

## What is identical and what differs

| Section | Java services (3) | frontend |
|---|---|---|
| `env`: APP_NAME, APP_PORT, ECR_REPOSITORY, HELM_*, SONAR_PROJECT_KEY | own values | own values |
| `failure_simulation` options | none, bad-readiness-probe, empty-dataset | none, bad-readiness-probe |
| Toolchain step | `setup-java` (Temurin 21, Maven cache) | `setup-node` (22, npm cache) |
| Version source | `pom.xml` | `package.json` |
| Build / tests | `mvn package` / `mvn test` | `npm ci`, lint, build / `npm run test:ci` |
| Test report / coverage | surefire XML / JaCoCo | `reports/junit.xml` / `coverage/` |
| SonarQube | sonar-maven-plugin, `target/sonar/report-task.txt` | `sonarqube-scan-action`, `.scannerwork/report-task.txt` |
| Gitleaks, Trivy, Docker build/tag, image handover | **identical** (skip-dirs differ) | + `BUILD_NUMBER` build-arg |
| deploy job (OIDC, ECR, EKS, Helm, validation, smoke, rollback, cleanup) | **identical** | **identical** |
| notify job, rollback.yml | **identical** | **identical** |
| deploy concurrency group | `banking-dev-<app>` | `banking-dev-frontend` |

The three Java `ci-cd.yml` files are byte-identical apart from the service name, repository name, title and port.

## The drift guard

```bash
python3 validation/check_workflow_drift.py .
# jobs: build-and-scan, deploy, notify; build-and-scan steps: 22, deploy steps: 16
# No drift: Java workflows identical; frontend shares all gates, deploy, rollback and notification steps.
```

Run it in a scheduled workflow of a small "platform" repository that checks out all four repositories, or before merging pipeline changes.

## Onboarding a new microservice (e.g. `loan-api`, port 8084)

1. Copy `.github/workflows/` from `banking-account-api`. Replace `account-api`, `Account API`, `banking-account-api` and `8082` with the new values (the deploy concurrency group follows automatically).
2. Add `helm/loan-api/`, the `Dockerfile`, a `loan-api)` case in `scripts/smoke-test.sh`, and the ECR repository in `scripts/create-ecr-repositories.sh`.
3. Add `repo:<org>/loan-api:environment:dev` to the IAM trust policy subjects (`setup-github-oidc.sh --apply`).
4. Create the environment `dev` with the `AWS_DEPLOY_ROLE_ARN` secret; add the service to the drift check's `APPS`.
5. Push to `main`.

## Change process for all four workflows

1. Change the reference (`banking-customer-api`), or the frontend for Node-only steps.
2. Propagate (copy and rename, or re-run the project generator) and run `actionlint` + the drift check.
3. Test in a branch: workflows on branches run build-and-scan only. Use `workflow_dispatch` with `deploy: false`. To test deploy steps, temporarily allow the branch in the `dev` environment's deployment branches.
4. Merge via pull requests, frontend first, then the backends, referencing the same change ID.

## When to move to reusable workflows

When there are more than about 5 services, several teams, a need to enforce gates centrally (organisation **required workflows / rulesets**), or frequent pipeline changes. The jobs and steps here map directly onto a reusable `java-service.yml` / `node-service.yml` with inputs `app-name` and `port`.
