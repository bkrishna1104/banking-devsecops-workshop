# 16 - DevSecOps Implementation

Diagram: [11 - security gates](../architecture/11-devsecops-security-gates.mmd).

## Controls across the lifecycle

| Phase | Control | Tool / mechanism | Gate behaviour |
|---|---|---|---|
| Code | Unit tests incl. probe and validation tests | JUnit 5, Mockito, Vitest | any failure blocks |
| Code | Static analysis, coverage, duplication, security hotspots | SonarQube + quality gate | gate ERROR blocks |
| Code | Secret detection (full Git history of the checkout) | Gitleaks + `.gitleaks.toml` | any finding blocks |
| Dependencies | SCA of `pom.xml` / `package-lock.json`, secrets in files | Trivy fs (`vuln,secret`) | fixable `TRIVY_FAIL_SEVERITY` blocks |
| IaC | Dockerfile / Helm misconfiguration | Trivy fs (`misconfig`) | reported and archived (advisory) |
| Image | OS packages + application libraries | Trivy image (before push) | fixable `TRIVY_FAIL_SEVERITY` blocks |
| Registry | Immutable tags, scan on push, lifecycle, encryption | Amazon ECR | immutability enforced by ECR |
| Identity | OIDC role session bound to repo + environment, least-privilege IAM, no AWS keys anywhere | GitHub OIDC, STS AssumeRoleWithWebIdentity, scoped policies | AccessDenied stops the pipeline |
| Cluster access | Namespaced RBAC, no cluster-admin, RBAC self-check | EKS access entry + Role | missing permission stops before deploy |
| Runtime | Non-root, read-only root FS, no capabilities, seccomp, no SA token | Helm security contexts + Pod Security `restricted` | non-compliant Pods rejected |
| Network | ClusterIP only, NGINX blocks actuator/swagger/h2, optional NetworkPolicy | Kubernetes | - |
| Release | Rollout + functional smoke test; automatic rollback | kubectl, smoke-test.sh, Helm | failure triggers rollback |
| Audit | Image tag/labels to commit and run URL; OIDC session name to run; archived reports | OCI labels, CloudTrail, workflow artifacts, environment deployment history | - |

## Gate configuration and tuning

| Setting | Default | Change it when |
|---|---|---|
| `TRIVY_FAIL_SEVERITY` | `CRITICAL` | mature projects: `HIGH,CRITICAL` |
| `--ignore-unfixed` | on | never off for the gate; unfixed issues are tracked via the archived full report |
| Quality gate | "Sonar way" (new code: coverage >= 80%, no new bugs/vulns, hotspots reviewed) | course-specific gates for demos (Lab 15) |
| Gitleaks rules | default + allowlist for lock files / build output | add narrow allowlist entries only for proven false positives |

## Exceptions process (production practice, documented for students)

1. Risk accepted by a named owner with expiry date, e.g. an entry in `.trivyignore` with a comment (`CVE-XXXX-YYYY  # not reachable: ... owner: ... expires: 2026-03-31`).
2. Reviewed in a pull request by security.
3. Re-evaluated automatically when the expiry passes (scheduled workflow).

## Reports produced per run (artifact `security-reports-<app>`, check run, coverage artifact)

`gitleaks-report.json` (redacted), `trivy-fs-report.txt` (vuln + secret + misconfig, all severities), `trivy-image-report.txt`, JUnit XML, JaCoCo HTML/XML (Java) or V8/lcov coverage (frontend). SonarQube keeps history per project.

## What the developer experiences

A failed gate stops the pipeline **before** an image is pushed or anything is deployed (Lab 18). The run graph shows exactly which step failed, the artifact report shows why, and troubleshooting scenarios 6-8 explain the fix.

## Validation

- Labs 15, 16 and 17 deliberately trip each gate.
- `aws ecr describe-images` lists only images from green builds.
- `kubectl -n banking-dev run bad --image=busybox --restart=Never -- sleep 1` is rejected by Pod Security.

## Further hardening (beyond the workshop)

Pin actions to commit SHAs (supply-chain protection for third-party actions), enable GitHub secret scanning push protection and Dependabot, use artifact attestations (`actions/attest-build-provenance`). Also: SBOM generation and attestation, image signing (cosign/AWS Signer) with admission verification (Kyverno/Gatekeeper), DAST (OWASP ZAP) against DEV, branch protection with required status checks, dependency update bots, runtime threat detection (GuardDuty EKS Runtime Monitoring), and secrets from AWS Secrets Manager via External Secrets.
