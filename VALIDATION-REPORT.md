# Validation Report

Produced while building this package (6 December 2026) - **GitHub Actions edition**. **Only checks listed under "Executed" were actually run.** The build environment had npm, PyPI, Go (stdlib only), Java 21 and Node 22, but **no access to Maven Central or Docker Hub, no Docker daemon, no helm/kubectl binaries, and no AWS, GitHub Actions, SonarQube or cluster access**. Everything that needs those is listed under "Not executed" with the exact commands to run.

## Executed - results

| # | Check | Tool / method | Result |
|---|---|---|---|
| 1 | Frontend lint | ESLint 9 (`npm run lint`) | **0 errors, 0 warnings** |
| 2 | Frontend unit tests | Vitest 3.2.7 + Testing Library (`npm run test:ci`) | **18/18 passed**; line coverage 97% (statements 97%, branches 86%) |
| 3 | Frontend production build | Vite 6.4.6 (`npm run build`) | **Built**; JS 168 kB (53 kB gzip), CSS 5.7 kB |
| 4 | Java syntax (66 files: main + tests, 3 services) | `java-parser` 3.0.1 | **66/66 parsed** |
| 5 | Java compile attempt | `javac` (JDK 21) without dependencies | only "package/symbol not found" errors for Spring/Jakarta/Swagger/SLF4J; **no errors in project-internal code detectable** - this is **not** a substitute for a Maven build |
| 6 | NGINX configuration | template rendered with K8s-style values, parsed by `crossplane` (context + argument checks) | **valid**; no unsubstituted variables. The image build also runs `nginx -t` |
| 7 | Shell scripts (14 files) | ShellCheck 0.11 (`-S warning`) | **0 warnings/errors** (info-level SC2015 only) |
| 8 | YAML syntax | yamllint 1.38 (compose, EKS access manifests, chart values/Chart.yaml) | **clean** |
| 9 | Helm charts (4) | Go `text/template` renderer implementing the Sprig/Helm functions the charts use (`validation/helm-renderer`), scenarios: DEV, all optional features on, missing image | **12/12 scenarios pass**: every manifest validates against **Kubernetes 1.31 OpenAPI schemas (strict)** via `kubernetes-validate`; Service names = DNS names; ClusterIP; non-root + read-only FS; selectors match; no unrendered `tpl`; HPA/PDB/NetworkPolicy only when enabled; `required` guard fires without image |
| 10 | GitHub Actions workflows (4 x ci-cd.yml + 4 x rollback.yml) | actionlint 1.7.12: syntax, expressions, contexts, job `needs`, action inputs, script-injection checks | **8/8 clean** |
| 11 | Shell inside workflows | actionlint's integrated ShellCheck on every `run:` block (verified to report an injected SC2086) | **0 findings** |
| 12 | Workflow schema | `check-jsonschema --builtin-schema vendor.github-workflows` (SchemaStore GitHub workflow schema) | **8/8 valid** |
| 13 | Workflow drift | `validation/check_workflow_drift.py`: same jobs and step names in all four; Java workflows identical after normalising service values; frontend shares the deploy/notify jobs and all scan/image steps; rollback.yml identical (verified to fail when a Trivy gate is removed) | **no drift** |
| 14 | IAM policy syntax and semantics | JSON parse of all IAM/ECR policies; `parliament` (Duo Labs) on the 6 permission policies | **no findings** |
| 15 | Hard-coded credentials | `validation/scan_secrets.py` (AWS keys, private keys, password literals, JWTs, 12-digit account IDs) | **none found** (AWS published documentation example keys allow-listed) |
| 16 | Cross-file consistency | ports, Service/DNS names, env var names (Helm and Spring/NGINX), ECR names, frontend paths and NGINX locations, RBAC verbs | **all consistent** |
| 17 | Documentation integrity | 226 relative Markdown links + all referenced scripts/policies | **0 broken**, 0 missing |
| 18 | Architecture diagrams (12) | `mermaid.parse` (Mermaid 11) | **12/12 valid** |

Re-run all of the above with `validation/run-offline-validation.sh` (exit code 0 at packaging time).

## Not executed - run these in your environment

| Check | Why not run here | Command |
|---|---|---|
| Java compile + unit/integration tests + JaCoCo (3 services) | Maven Central unreachable | `cd banking-<svc>-api && mvn -B -ntp verify` |
| Dependency versions resolve | same | Spring Boot **3.5.3**, springdoc **2.8.9**, JaCoCo **0.8.13**, sonar-maven-plugin **5.1.0.4751** were chosen as mutually compatible releases but **not resolved** here. Upgrade to the latest patch releases before the workshop, because the Trivy gate will flag known CVEs in older versions: `mvn versions:display-parent-updates versions:display-property-updates` |
| Docker image builds (4) and `nginx -t` in the image | no Docker daemon / Docker Hub | `DOCKER_BUILDKIT=1 docker build -t <app>:test <repo>`; verify base image tags exist (`maven:3.9.9-eclipse-temurin-21-alpine`, `eclipse-temurin:21.0.7_6-jre-alpine`, `node:22.16.0-alpine3.21`, `nginxinc/nginx-unprivileged:1.28.0-alpine`) and bump to current patched tags |
| Dockerfile lint | hadolint binary download not permitted | `hadolint <repo>/Dockerfile` |
| Real Helm lint/template and server-side dry run | helm/kubectl unavailable | `helm lint helm/<app> -f helm/<app>/values-dev.yaml --set image.repository=r --set image.tag=1.0.0-1-abcdef0` and `helm template ... \| kubectl apply --dry-run=server -n banking-dev -f -` |
| Real workflow runs (OIDC, SonarQube, Gitleaks, Trivy actions, ECR push, EKS deploy, rollback) | no GitHub / AWS access from this workspace | `gh workflow run ci-cd.yml -f deploy=false`, then `-f deploy=true`; `gh workflow run rollback.yml -f reason=test` |
| SonarQube, Gitleaks, Trivy scans | tools/servers unavailable | run the workflows; or locally `gitleaks detect --source . -v`, `trivy fs .`, `trivy image <img>` |
| Lab 16 detection of the fictitious key | Gitleaks not available | `gitleaks detect --source . -v` on the lab branch (generic-api-key rule) |
| AWS IAM, ECR, EKS access, deployments, rollbacks, smoke tests | no AWS/cluster access | `QUICKSTART.md` sections 1-8; `scripts/validate-environment.sh`, `scripts/validate-deployment.sh`, `scripts/smoke-test.sh` |
| IAM Access Analyzer policy validation | no AWS access | `aws accessanalyzer validate-policy --policy-type IDENTITY_POLICY --policy-document file://<rendered.json>` |
| docker-compose local stack | no Docker | `docker compose up --build && scripts/smoke-test.sh --local` |

No test, deployment or validation is claimed as successful unless it appears in the "Executed" table.

## Known limitations and assumptions

- The Helm renderer is a faithful subset (Go `text/template` + the functions used), not Helm itself. Run the real `helm lint`/`helm template` before the workshop.
- actionlint proves workflow syntax, expression/context validity and shell correctness. It does not prove the runtime behaviour of third-party actions (pinned to release tags that were not resolved here); the first real run confirms them. Pin them to commit SHAs before production use.
- Version pins reflect releases the author is confident are mutually compatible. Treat Trivy findings on them as expected maintenance (Lab 17 discusses exactly this).
