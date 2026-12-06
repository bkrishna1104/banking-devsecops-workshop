# Appendix - Resource Reference

Every resource and configuration in the project, in the same nine-point format. Scenario numbers refer to 18-TROUBLESHOOTING-GUIDE.md.

## GitHub repositories (4)

| Aspect | Detail |
|---|---|
| What it is | Independent Git repo per app, each with its own workflows |
| Why it is required | Independent versioning, ownership and pipelines |
| Where it is configured | GitHub org; `<repo>/` folders |
| Dependencies | GitHub Actions enabled |
| How it works | Push/PR events trigger `.github/workflows/ci-cd.yml` |
| How to validate | `gh repo view <org>/<repo>` |
| What happens if it fails | No runs |
| How to troubleshoot | Scenario 2, 22 |
| Production best practice | Branch protection / rulesets + required checks, CODEOWNERS |

## GitHub Actions runner

| Aspect | Detail |
|---|---|
| What it is | Machine executing workflow jobs (hosted ubuntu-24.04 or self-hosted) |
| Why it is required | Builds, scans, Docker, AWS/K8s CLIs |
| Where it is configured | `runs-on: vars.BANKING_RUNNER || ubuntu-24.04`; `scripts/install-runner-tools.sh` |
| Dependencies | Docker; network path to EKS API/SonarQube |
| How it works | GitHub assigns queued jobs to runners with matching labels |
| How to validate | Step "01 Prepare workspace" prints the runner |
| What happens if it fails | Jobs stay queued |
| How to troubleshoot | Scenario 1 |
| Production best practice | Ephemeral self-hosted runners in the VPC for private endpoints |

## GitHub secrets and variables

| Aspect | Detail |
|---|---|
| What it is | Encrypted secrets (repo/environment/org) and plain variables |
| Why it is required | No secrets in Git |
| Where it is configured | Settings > Secrets and variables (08-GITHUB-ACTIONS-SETUP.md) |
| Dependencies | Environment dev for AWS_DEPLOY_ROLE_ARN |
| How it works | Passed to steps via `env:`/`with:`, masked in logs |
| How to validate | `gh secret list`, `gh variable list` |
| What happens if it fails | Empty value / auth failures |
| How to troubleshoot | Scenario 5, 10 |
| Production best practice | Environment-scoped secrets, OIDC instead of keys, org-level variables |

## Workflows ci-cd.yml + rollback.yml (x4)

| Aspect | Detail |
|---|---|
| What it is | Complete CI/CD and manual rollback workflow in every repository |
| Why it is required | Every step visible and owned by the service repo |
| Where it is configured | `<repo>/.github/workflows/` |
| Dependencies | Actions, secrets, variables, environment dev |
| How it works | Jobs build-and-scan -> deploy -> notify (06-CICD-ARCHITECTURE.md) |
| How to validate | `actionlint`; a green run |
| What happens if it fails | Run fails at the broken step |
| How to troubleshoot | 13-WORKFLOW-EXPLAINED.md |
| Production best practice | Pin actions to SHAs; reusable workflows beyond ~5 services |

## Workflow drift check

| Aspect | Detail |
|---|---|
| What it is | Script comparing the four repositories' workflows |
| Why it is required | Prevent copies diverging (one repo skipping a gate) |
| Where it is configured | `validation/check_workflow_drift.py` |
| Dependencies | python3 + PyYAML |
| How it works | Normalises service names; compares jobs, step names and shared jobs |
| How to validate | `python3 validation/check_workflow_drift.py .` |
| What happens if it fails | Reports the diverging jobs; exit 1 |
| How to troubleshoot | 14-PIPELINE-STANDARDISATION.md |
| Production best practice | Run on every pipeline change / scheduled |

## SonarQube + quality gate

| Aspect | Detail |
|---|---|
| What it is | Static analysis server and pass/fail policy |
| Why it is required | Block low-quality / insecure code |
| Where it is configured | Variable SONAR_HOST_URL, secret SONAR_TOKEN; SonarQube gates |
| Dependencies | Network path from runner |
| How it works | Scanner uploads report; quality gate action polls the task result |
| How to validate | `api/qualitygates/project_status` |
| What happens if it fails | Workflow stops before image build |
| How to troubleshoot | Scenario 5, 6 |
| Production best practice | Gate on new code; SonarLint in IDE |

## Gitleaks

| Aspect | Detail |
|---|---|
| What it is | Secret scanner |
| Why it is required | Prevent credential leaks |
| Where it is configured | `gitleaksScan` / stage 8; `.gitleaks.toml` |
| Dependencies | gitleaks binary |
| How it works | Scans Git history with regex/entropy rules |
| How to validate | `gitleaks detect --source .` |
| What happens if it fails | Build fails; redacted report |
| How to troubleshoot | Scenario 7 |
| Production best practice | Pre-commit hooks; rotate on any finding |

## Trivy (fs + image)

| Aspect | Detail |
|---|---|
| What it is | Vulnerability/secret/misconfig scanner |
| Why it is required | Block known CVEs before publishing |
| Where it is configured | stages 9 and 12; `TRIVY_FAIL_SEVERITY` |
| Dependencies | Trivy DB download |
| How it works | Matches package versions against advisories |
| How to validate | `trivy fs|image --exit-code 1` |
| What happens if it fails | Build fails; report archived |
| How to troubleshoot | Scenario 8 |
| Production best practice | HIGH gate, SBOM, continuous rescanning (Inspector) |

## Dockerfile (x4)

| Aspect | Detail |
|---|---|
| What it is | Multi-stage image definition |
| Why it is required | Small, non-root, reproducible images |
| Where it is configured | each repo root |
| Dependencies | Base images, BuildKit |
| How it works | Build stage compiles; runtime stage copies artefact |
| How to validate | `docker build`; `inspect User` |
| What happens if it fails | Build fails / container crashes |
| How to troubleshoot | Scenario 9, 15; 12-DOCKERFILE-EXPLAINED.md |
| Production best practice | Digest pinning, signing, distroless |

## ECR repositories (x4)

| Aspect | Detail |
|---|---|
| What it is | Private image registry |
| Why it is required | Store scanned, immutable images |
| Where it is configured | `scripts/create-ecr-repositories.sh`, `aws/ecr/` |
| Dependencies | IAM permissions |
| How it works | Push via token auth; nodes pull with node role |
| How to validate | `--validate-only` |
| What happens if it fails | Push/pull failures |
| How to troubleshoot | Scenario 10, 11, 14 |
| Production best practice | Immutable tags, Inspector, cross-region replication |

## IAM deploy role + GitHub OIDC

| Aspect | Detail |
|---|---|
| What it is | Role assumed by the deploy job via OIDC |
| Why it is required | Short-lived least-privilege AWS access, no keys |
| Where it is configured | `aws/iam/*.json`, `setup-github-oidc.sh` |
| Dependencies | IAM OIDC provider, environment dev |
| How it works | AssumeRoleWithWebIdentity with sub = repo:<org>/<repo>:environment:dev |
| How to validate | `simulate-principal-policy`, CloudTrail |
| What happens if it fails | Step 13 fails / AccessDenied later |
| How to troubleshoot | Scenario 10-12 |
| Production best practice | One role per environment; explicit subjects; Access Analyzer |

## EKS access entry

| Aspect | Detail |
|---|---|
| What it is | IAM-to-Kubernetes identity mapping |
| Why it is required | Let the deploy role authenticate to the cluster |
| Where it is configured | `aws/eks-access/setup-eks-access.sh` |
| Dependencies | Cluster auth mode API(_AND_CONFIG_MAP) |
| How it works | Maps role to group `banking-cicd-deployers` |
| How to validate | `aws eks describe-access-entry` |
| What happens if it fails | `Unauthorized` |
| How to troubleshoot | Scenario 12 |
| Production best practice | No cluster-admin access policies for CI |

## Namespace + RBAC

| Aspect | Detail |
|---|---|
| What it is | Isolation boundary + permissions |
| Why it is required | Least privilege, Pod Security |
| Where it is configured | `aws/eks-access/namespace.yaml`, `cicd-deployer-rbac.yaml` |
| Dependencies | Access entry group name |
| How it works | RBAC evaluates Role rules for the group |
| How to validate | `kubectl auth can-i ... --as-group` |
| What happens if it fails | `Forbidden` |
| How to troubleshoot | Scenario 13 |
| Production best practice | Namespace per team/env, policy-as-code |

## Temporary kubeconfig

| Aspect | Detail |
|---|---|
| What it is | Per-build cluster connection file |
| Why it is required | No shared/static cluster credentials |
| Where it is configured | step 16 (`$RUNNER_TEMP/kubeconfig`) |
| Dependencies | AWS CLI, deploy role |
| How it works | Exec plugin mints 15-min tokens |
| How to validate | `kubectl get ns banking-dev` |
| What happens if it fails | Auth errors |
| How to troubleshoot | Scenario 12 |
| Production best practice | GitOps pull model for prod |

## Helm chart (x4)

| Aspect | Detail |
|---|---|
| What it is | Templated Kubernetes package |
| Why it is required | Versioned, repeatable, rollback-able deploys |
| Where it is configured | `<repo>/helm/<app>/` |
| Dependencies | Helm 3, values files |
| How it works | Renders templates; tracks revisions in Secrets |
| How to validate | `helm lint` / `helm template` |
| What happens if it fails | Release failed / pending |
| How to troubleshoot | Scenario 18 |
| Production best practice | OCI chart registry, values schema |

## Deployment + probes

| Aspect | Detail |
|---|---|
| What it is | Pod controller with health checks |
| Why it is required | Zero-downtime rollouts, self-healing |
| Where it is configured | `templates/deployment.yaml`, values probes |
| Dependencies | Image, ConfigMap, SA |
| How it works | RollingUpdate gated by readiness |
| How to validate | `kubectl rollout status` |
| What happens if it fails | Pods not Ready / restarts |
| How to troubleshoot | Scenario 15, 19 |
| Production best practice | >= 2 replicas, PDB, topology spread |

## Service (ClusterIP)

| Aspect | Detail |
|---|---|
| What it is | Stable virtual IP + DNS name |
| Why it is required | Service discovery, no public exposure |
| Where it is configured | `templates/service.yaml` |
| Dependencies | Ready Pods (endpoints) |
| How it works | kube-proxy forwards to endpoints |
| How to validate | `kubectl get endpoints <app>` |
| What happens if it fails | Connection refused / DNS failure |
| How to troubleshoot | Scenario 17 |
| Production best practice | Treat names as contracts; mTLS via mesh |

## ConfigMap

| Aspect | Detail |
|---|---|
| What it is | Non-secret runtime configuration |
| Why it is required | Same image across environments |
| Where it is configured | `templates/configmap.yaml`, `config:` values |
| Dependencies | Helm values (tpl) |
| How it works | `envFrom` env vars; checksum restarts Pods |
| How to validate | `kubectl get cm <app>-config -o yaml` |
| What happens if it fails | Wrong behaviour / crash |
| How to troubleshoot | Scenario 15, 17 |
| Production best practice | Secrets via Secrets Manager + External Secrets |

## ServiceAccount

| Aspect | Detail |
|---|---|
| What it is | Workload identity |
| Why it is required | Per-app identity; no API token |
| Where it is configured | `templates/serviceaccount.yaml` |
| Dependencies | - |
| How it works | Token not mounted (automount false) |
| How to validate | `kubectl get sa` |
| What happens if it fails | Only relevant if IRSA used |
| How to troubleshoot | - |
| Production best practice | IRSA/Pod Identity for AWS access |

## HPA / PDB / NetworkPolicy

| Aspect | Detail |
|---|---|
| What it is | Optional scaling, disruption and network controls |
| Why it is required | Production readiness, toggled for class |
| Where it is configured | values `autoscaling`, `podDisruptionBudget`, `networkPolicy` |
| Dependencies | metrics-server; >=2 replicas; NP engine |
| How it works | Rendered only when enabled |
| How to validate | `helm template --set x.enabled=true` |
| What happens if it fails | Blocked drains / blocked traffic |
| How to troubleshoot | Scenario 16, 17 |
| Production best practice | Enable all three in prod |

## Helm test Pod

| Aspect | Detail |
|---|---|
| What it is | In-cluster connectivity test |
| Why it is required | Proves Service + DNS from inside |
| Where it is configured | `templates/tests/test-connection.yaml` |
| Dependencies | curl image reachable |
| How it works | `helm test` runs and deletes it |
| How to validate | `helm test <rel> --logs` |
| What happens if it fails | Test fails |
| How to troubleshoot | Scenario 14 (image pull), 17 |
| Production best practice | Mirror test image into ECR |

## NGINX reverse proxy

| Aspect | Detail |
|---|---|
| What it is | Static UI server + API gateway |
| Why it is required | One origin, backends hidden |
| Where it is configured | `banking-frontend/nginx/default.conf.template` |
| Dependencies | Upstream FQDNs, CoreDNS |
| How it works | envsubst at start; resolver at request time |
| How to validate | `/healthz`, frontend smoke test |
| What happens if it fails | 502/504 for API calls |
| How to troubleshoot | Scenario 17 |
| Production best practice | Ingress/ALB with TLS + WAF in front |

## H2 synthetic data

| Aspect | Detail |
|---|---|
| What it is | In-memory database seeded at start-up |
| Why it is required | Zero-cost realistic data |
| Where it is configured | `DataInitializer`, `BANKING_DATA_*` |
| Dependencies | Same sizes/seed across services |
| How it works | Deterministic generators + JDBC batch |
| How to validate | `/api/v1/info` dataset counts |
| What happens if it fails | Empty data / mismatched IDs |
| How to troubleshoot | Scenario 20 |
| Production best practice | Never in production - use RDS/Aurora |

## Smoke test script

| Aspect | Detail |
|---|---|
| What it is | Post-deploy functional check |
| Why it is required | Catch what health checks miss |
| Where it is configured | `scripts/smoke-test.sh` (each repo) |
| Dependencies | kubectl port-forward permission |
| How it works | Port-forward + curl with expected content |
| How to validate | exit code 0 |
| What happens if it fails | Pipeline rolls back |
| How to troubleshoot | Scenario 20 |
| Production best practice | Synthetic monitoring in all envs |
