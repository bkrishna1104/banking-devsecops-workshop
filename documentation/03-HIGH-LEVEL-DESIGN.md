# 03 - High-Level Design

See diagrams 1, 2 and 9 in [`architecture/README.md`](../architecture/README.md).

## Building blocks

| Block | Existing / New | Responsibility |
|---|---|---|
| GitHub (4 repos) | New repos | Source of truth for code, Dockerfiles, Helm charts, pipelines |
| GitHub Actions (hosted or self-hosted runner) | Existing platform | Runs the workflows: builds, scans, docker, aws, helm |
| Workflows `ci-cd.yml` + `rollback.yml` (x4) | New | Complete pipeline in every repository, kept consistent by a drift check |
| SonarQube | Existing | Static analysis + quality gate |
| Gitleaks, Trivy | Container / action in the workflow | Secret scanning; dependency, IaC and image vulnerability scanning |
| Amazon ECR | 4 new repositories | Immutable, scanned image storage |
| AWS IAM | OIDC provider + role `banking-gha-deployer` | Short-lived deploy identity for GitHub Actions (no keys) |
| Amazon EKS | Existing cluster | Runs the workloads |
| Namespace `banking-dev` | New | Isolation boundary for the DEV environment |
| Helm | Tool | Packaging, versioned releases, rollback |

## Runtime view

Browser -> **frontend** (NGINX: static React + reverse proxy) -> **customer-api**, **account-api** and **transaction-api** (ClusterIP Services, Kubernetes DNS). account-api calls customer-api. transaction-api calls account-api. Each backend owns its data (database-per-service pattern, here in-memory H2).

## Delivery view

`pull request` -> build and all gates; `merge to main` -> GitHub Actions: **build -> test -> SonarQube gate -> Gitleaks -> Trivy fs -> docker build -> Trivy image -> ECR push -> EKS deploy (Helm) -> rollout validation -> smoke test**. On failure after deployment started, the build runs a **Helm rollback**. It always sends a **notification** and runs **cleanup**.

## Key design decisions

| Decision | Rationale |
|---|---|
| One Helm chart per service, same template set | Independent releases and rollbacks; consistency across teams |
| Service name = chart name, fixed | Service names are DNS contracts between microservices |
| NGINX reverse proxy in the frontend Pod | One origin for the browser (no CORS), backends never exposed |
| Immutable image tags `version-build-sha` | Deterministic deploys and rollbacks; full traceability |
| GitHub OIDC -> IAM role per run, bound to environment `dev` | No long-lived keys; only main via the dev environment can deploy; auditable in CloudTrail |
| EKS access entry + namespaced RBAC | The workflow can deploy only into `banking-dev` |
| Security gates before push | Vulnerable or non-compliant images never reach ECR |
| Explicit rollback stage (not `--atomic`) | Teaches the mechanism; also covers smoke-test failures after a "successful" Helm upgrade |
| Optional HPA/PDB/NetworkPolicy | Classroom clusters differ in capacity and CNI capabilities |

## Environments

Only **DEV** (`banking-dev`). The `values.yaml` + `values-<env>.yaml` split and the `environment` label make adding TEST/PROD a configuration exercise.
