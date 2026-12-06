# 18 - Production Troubleshooting Guide

TechVantageSolutions Banking DevSecOps Workshop. 22 scenarios, each with symptoms, error messages, causes, investigation, root cause, resolution, validation, prevention and interview questions.

Namespace used in commands: `banking-dev`. Replace `customer-api` with the affected component.

| # | Scenario | Workshop use |
|---|---|---|
| 1 | [Runner unavailable / job stuck in queue](#1-runner-unavailable--job-stuck-in-queue) | Student practice |
| 2 | [Checkout failure](#2-checkout-failure) | Student practice |
| 3 | [Maven compilation failure](#3-maven-compilation-failure) | Student practice |
| 4 | [Unit test failure](#4-unit-test-failure) | Student practice |
| 5 | [SonarQube connectivity failure](#5-sonarqube-connectivity-failure) | Student practice |
| 6 | [SonarQube quality gate failure](#6-sonarqube-quality-gate-failure) | **LIVE demo** |
| 7 | [Gitleaks secret detection](#7-gitleaks-secret-detection) | **LIVE demo** |
| 8 | [Trivy vulnerability detection](#8-trivy-vulnerability-detection) | **LIVE demo** |
| 9 | [Docker build failure](#9-docker-build-failure) | Student practice |
| 10 | [AWS OIDC authentication failure](#10-aws-oidc-authentication-failure) | Student practice |
| 11 | [ECR push permission denied](#11-ecr-push-permission-denied) | Student practice |
| 12 | [EKS authentication failure](#12-eks-authentication-failure) | Student practice |
| 13 | [Kubernetes RBAC forbidden error](#13-kubernetes-rbac-forbidden-error) | Student practice |
| 14 | [ImagePullBackOff](#14-imagepullbackoff) | Student practice |
| 15 | [CrashLoopBackOff](#15-crashloopbackoff) | Student practice |
| 16 | [Pod Pending](#16-pod-pending) | Student practice |
| 17 | [Kubernetes DNS resolution failure](#17-kubernetes-dns-resolution-failure) | Student practice |
| 18 | [Helm deployment failure](#18-helm-deployment-failure) | Student practice |
| 19 | [Readiness probe failure](#19-readiness-probe-failure) | **LIVE demo** |
| 20 | [Smoke test failure](#20-smoke-test-failure) | **LIVE demo** |
| 21 | [Failed deployment rollback](#21-failed-deployment-rollback) | **LIVE demo** |
| 22 | [Workflow not triggered](#22-workflow-not-triggered) | Student practice |

LIVE scenarios are demonstrated during Hours 3 and 7; the others are independent practice (see 20-STUDENT-LAB-MANUAL.md, "Practice exercises").

## 1. Runner unavailable / job stuck in queue

**Workshop use:** Student practice

**Symptoms.** Jobs stay "Queued" with "Waiting for a runner to pick up this job"; or a self-hosted runner shows Offline in Settings > Actions > Runners.

**Typical error messages**

```text
Waiting for a runner to pick up this job...
The runner has received a shutdown signal
No space left on device
```

**Possible causes**

- `BANKING_RUNNER` label set but no online runner has that label
- Self-hosted runner service stopped / instance out of disk
- Organisation runner group not granted to the repository
- GitHub-hosted minutes/concurrency limit reached

**Investigation commands**

```bash
gh api repos/<org>/<repo>/actions/runners --jq ".runners[] | {name,status,labels:[.labels[].name]}"
gh variable list --repo <org>/<repo> | grep BANKING_RUNNER
ssh <runner-host> "df -h; sudo ./svc.sh status"   # self-hosted
```

**Root cause identification.** The runners API shows whether any online runner carries the requested label; the runner diagnostic log (_diag/) shows disconnect reasons.

**Resolution**

1. Start/repair the runner or delete the BANKING_RUNNER variable to fall back to ubuntu-24.04
2. Free disk: `docker system prune -af --filter "until=24h"`
3. Grant the runner group access to the repository

**Validation**

- Run picked up within seconds; step "01 Prepare workspace" prints the runner name

**Preventive measures**

- Ephemeral self-hosted runners (Actions Runner Controller / --ephemeral)
- Disk alarms on runners
- Keep hosted fallback documented

**Scenario-based interview questions**

- **Q:** A job waits forever for a runner. What do you check?
  **A:** `runs-on` labels vs registered runner labels and status, runner group access for the repository, and concurrency/minute limits.
- **Q:** Why prefer ephemeral runners?
  **A:** Every job starts clean: no leaked credentials, Docker images or workspace state between jobs, and capacity scales on demand.

---

## 2. Checkout failure

**Workshop use:** Student practice

**Symptoms.** Step "02 Checkout" fails within seconds.

**Typical error messages**

```text
fatal: could not read Username for 'https://github.com': terminal prompts disabled
Error: The process '/usr/bin/git' failed with exit code 128
remote: Repository not found.
```

**Possible causes**

- Workflow `permissions` removed `contents: read`
- Checking out another private repository without a token
- Self-hosted runner cannot reach github.com (proxy/egress)

**Investigation commands**

```bash
grep -n -A3 "^permissions" .github/workflows/ci-cd.yml
curl -sI https://github.com | head -1   # from the runner
# Run log: "Fetching the repository" section
```

**Root cause identification.** The checkout log shows whether the failure is authentication (permissions/token) or network.

**Resolution**

1. Restore `permissions: contents: read`
2. Use a GitHub App token for cross-repository checkouts
3. Allow egress to github.com:443 from the runner subnet

**Validation**

- Re-run: checkout prints the commit SHA and the job summary shows the image tag

**Preventive measures**

- Keep permissions explicit per job; review workflow changes in PRs

**Scenario-based interview questions**

- **Q:** Where does actions/checkout get its credentials?
  **A:** From the automatic GITHUB_TOKEN, scoped by the workflow/job `permissions` block; it is valid only for the run.
- **Q:** Why does the workflow use fetch-depth: 0?
  **A:** Gitleaks scans the full history; a shallow clone would hide secrets committed in earlier commits.

---

## 3. Maven compilation failure

**Workshop use:** Student practice

**Symptoms.** Step "03 Build" fails; no test reports exist.

**Typical error messages**

```text
[ERROR] COMPILATION ERROR : cannot find symbol
[ERROR] Source option 21 is no longer supported / invalid target release: 21
Could not transfer artifact ... from/to central
```

**Possible causes**

- Code error introduced by the commit
- setup-java step changed / self-hosted runner PATH overrides Java 21
- No access to Maven Central / corporate proxy not configured

**Investigation commands**

```bash
# Run log of "02 Set up Java 21": resolved JDK version
mvn -B -ntp -DskipTests clean package   # reproduce locally
curl -sI https://repo.maven.apache.org/maven2/ | head -1
```

**Root cause identification.** The first `[ERROR]` line after "COMPILATION ERROR" names the file and line; a "release version" error points to the JDK, a transfer error to the network.

**Resolution**

1. Fix the code and push again
2. Keep `java-version: 21` in setup-java
3. Configure a Maven mirror (settings.xml via setup-java `server-id`) for restricted networks

**Validation**

- `mvn -B -ntp -DskipTests clean package` succeeds locally and in the workflow

**Preventive measures**

- Pin the JDK version in setup-java
- Run `mvn verify` in a pre-commit hook or PR build

**Scenario-based interview questions**

- **Q:** Why does the pipeline compile with `-DskipTests` and run tests in a separate step?
  **A:** Separate steps give separate timings and failure messages, and test results can be published even when tests fail.
- **Q:** How would you speed up Maven in CI?
  **A:** Cache the local repository (here `.m2/repository` in the workspace or a shared volume), use `-ntp`, avoid `clean` where safe, and parallelise with `-T 1C`.

---

## 4. Unit test failure

**Workshop use:** Student practice

**Symptoms.** Step "04 Unit tests" fails (continue-on-error), the JUnit check run shows red tests, then "05 Enforce unit test result" fails the job.

**Typical error messages**

```text
Tests run: 9, Failures: 1, Errors: 0
Unit tests failed (exit 1) - deployment blocked
```

**Possible causes**

- Real regression in the commit
- Test depends on ordering/shared state (H2 data mutated by another test)
- Time-zone or locale dependent assertion

**Investigation commands**

```bash
# Run page > check run "<app> unit tests" > annotations with the stack trace
mvn -B test -Dtest=CustomerApiIntegrationTest
cat target/surefire-reports/*.txt
```

**Root cause identification.** The JUnit report shows expected vs actual; reproduce with `-Dtest=` locally.

**Resolution**

1. Fix the code or the incorrect test
2. Make tests independent (unique data, no order assumptions)

**Validation**

- All tests green; "Publish Test Reports" passes and the pipeline continues to SonarQube

**Preventive measures**

- Run tests on every PR
- Use fixed clocks (`Clock` bean) and explicit time zones in tests

**Scenario-based interview questions**

- **Q:** Why record the test exit code instead of failing immediately?
  **A:** So the JUnit/coverage reports are always published; the next step then fails the job explicitly. Developers get the diagnostics either way.
- **Q:** How do you stop flaky tests from blocking releases without hiding real failures?
  **A:** Quarantine them with a tracked issue, fix root causes (shared state, timing), and never auto-retry the whole suite silently.

---

## 5. SonarQube connectivity failure

**Workshop use:** Student practice

**Symptoms.** Step "06 SonarQube analysis" fails before analysis starts.

**Typical error messages**

```text
SonarQube server [https://sonarqube...] can not be reached
Not authorized. Please check the user token
Expected URL scheme 'http' or 'https' but no scheme was found
```

**Possible causes**

- Variable SONAR_HOST_URL missing or wrong
- Secret SONAR_TOKEN missing/expired (or a fork PR: secrets unavailable)
- SonarQube internal-only while using GitHub-hosted runners

**Investigation commands**

```bash
gh variable list --repo <org>/<repo> | grep SONAR
gh secret list --repo <org>/<repo> | grep SONAR_TOKEN
curl -s $SONAR_HOST_URL/api/system/status
curl -s -u <token>: $SONAR_HOST_URL/api/authentication/validate
```

**Root cause identification.** `api/system/status` (reachability) and `authentication/validate` (token) separate network from credential problems.

**Resolution**

1. Set SONAR_HOST_URL / SONAR_TOKEN
2. Use a self-hosted runner in the VPC (BANKING_RUNNER) for internal SonarQube
3. Allow-list runner egress to SonarQube

**Validation**

- Step log ends with "ANALYSIS SUCCESSFUL" and a dashboard URL

**Preventive measures**

- Monitor SonarQube health; project tokens with expiry reminders

**Scenario-based interview questions**

- **Q:** How does the workflow authenticate to SonarQube without storing the token in Git?
  **A:** Encrypted repository secret SONAR_TOKEN passed to the scanner through `env:`; GitHub masks it in logs.
- **Q:** Why do pull requests from forks fail the Sonar step?
  **A:** Secrets are not exposed to workflows triggered from forks; use a separate trusted workflow or skip analysis for forks.

---

## 6. SonarQube quality gate failure

**Workshop use:** LIVE demonstration

**Symptoms.** Step "07 Quality gate" fails; Docker steps are skipped.

**Typical error messages**

```text
Quality Gate has FAILED.
The step has timed out after 10 minutes
```

**Possible causes**

- New code violates gate conditions (coverage < 80%, new bugs/vulnerabilities, duplications)
- SonarQube background task queue slow / stuck (timeout)
- Wrong report-task.txt path

**Investigation commands**

```bash
# SonarQube > Project > Quality Gate tab: failed conditions
curl -s -u <token>: "$SONAR_HOST_URL/api/qualitygates/project_status?projectKey=banking-customer-api" | jq
cat target/sonar/report-task.txt   # or .scannerwork/report-task.txt
```

**Root cause identification.** The project status API lists each failed condition with actual vs threshold; the CE task in report-task.txt shows processing status.

**Resolution**

1. Fix the reported issues or add tests to raise coverage
2. Check SonarQube compute engine health for timeouts

**Validation**

- Gate passes; workflow continues to "08 Secret scan"

**Preventive measures**

- SonarLint in the IDE
- Gate on NEW code
- Require the build-and-scan check in branch protection

**Scenario-based interview questions**

- **Q:** Why is the quality gate before the Docker build?
  **A:** Fail fast and cheap: no image is built or stored for code that does not meet the standard.
- **Q:** Why is no SonarQube webhook needed here?
  **A:** The quality gate action polls the analysis task status through the API using the report-task.txt written by the scanner.

---

## 7. Gitleaks secret detection

**Workshop use:** LIVE demonstration

**Symptoms.** Step "08 Secret scan (Gitleaks)" fails; gitleaks-report.json in artifact security-reports-<app>.

**Typical error messages**

```text
leaks found: 1
Finding: aws_secret_access_key = REDACTED  RuleID: aws-access-token
```

**Possible causes**

- A credential was committed (even if later deleted, it remains in history)
- Test fixture resembling a key

**Investigation commands**

```bash
jq ".[] | {RuleID, File, StartLine, Commit}" reports/gitleaks-report.json
gitleaks detect --source . --redact -v
git log -p -S "<fragment>"
```

**Root cause identification.** The report gives rule, file, line and commit of every finding.

**Resolution**

1. ROTATE the exposed credential immediately (assume compromise)
2. Remove it from history (git filter-repo) and force-push after team agreement
3. For genuine false positives add a narrow allowlist entry in `.gitleaks.toml`

**Validation**

- `gitleaks detect --source . --exit-code 1` returns 0; the workflow passes the step

**Preventive measures**

- Pre-commit hook running gitleaks
- Never put credentials in code: GitHub secrets, OIDC, AWS Secrets Manager, IRSA

**Scenario-based interview questions**

- **Q:** A developer deleted a leaked key in the next commit. Is the incident closed?
  **A:** No. The key is still in Git history and possibly in clones/forks; it must be revoked and rotated, then history cleaned.
- **Q:** Why use `--redact`?
  **A:** So the CI log and archived report do not re-expose the secret to everyone who can read the workflow logs.

---

## 8. Trivy vulnerability detection

**Workshop use:** LIVE demonstration

**Symptoms.** Step "09 Trivy filesystem scan - gate" or "12 Trivy image scan - gate" fails.

**Typical error messages**

```text
Total: 2 (CRITICAL: 2)
CVE-20XX-XXXXX  org.example:library  installed 1.2.3  fixed 1.2.4
```

**Possible causes**

- Vulnerable dependency version in pom.xml / package-lock.json
- Outdated base image packages (OS layer)

**Investigation commands**

```bash
gh run download <run-id> -n security-reports-customer-api && cat trivy-fs-report.txt
trivy image --severity CRITICAL,HIGH --ignore-unfixed customer-api:<tag>
mvn dependency:tree -Dincludes=<groupId>   # who pulls the library in
npm ls <package>
```

**Root cause identification.** Trivy shows package, installed version and the fixed version; the image report separates OS packages from application libraries.

**Resolution**

1. Upgrade the dependency (or Spring Boot parent) to the fixed version
2. Bump the base image ARG (e.g. RUNTIME_IMAGE) to a patched tag
3. Only if not exploitable: documented, time-boxed entry in `.trivyignore` with justification

**Validation**

- Re-scan passes with the configured TRIVY_FAIL_SEVERITY

**Preventive measures**

- Dependabot/Renovate for dependency updates
- Rebuild images regularly to pick up base image patches
- ECR scan on push / Amazon Inspector for continuous rescanning

**Scenario-based interview questions**

- **Q:** Why scan both the filesystem and the image?
  **A:** The filesystem scan finds vulnerable declared dependencies early; the image scan also covers the OS packages and everything actually shipped.
- **Q:** What does `--ignore-unfixed` trade off?
  **A:** It avoids blocking on CVEs with no available fix (nothing actionable) but those risks must still be tracked and reviewed.

---

## 9. Docker build failure

**Workshop use:** Student practice

**Symptoms.** Step "10 Docker build" fails.

**Typical error messages**

```text
the --mount option requires BuildKit
failed to solve: maven:3.9.9-eclipse-temurin-21-alpine: not found
permission denied while trying to connect to the Docker daemon socket
COPY failed: file not found in build context
```

**Possible causes**

- BuildKit disabled (old Docker)
- Runner cannot reach Docker Hub / rate limited
- Self-hosted runner user not in docker group
- File excluded by .dockerignore

**Investigation commands**

```bash
docker version; docker buildx version
id runner   # self-hosted: docker group?
DOCKER_BUILDKIT=1 docker build --progress=plain .
cat .dockerignore
```

**Root cause identification.** `--progress=plain` shows the exact failing instruction.

**Resolution**

1. Upgrade Docker >= 23 or export DOCKER_BUILDKIT=1
2. Mirror base images into ECR and pass `--build-arg RUNTIME_IMAGE=...`
3. `usermod -aG docker runner` and restart the runner service
4. Adjust .dockerignore

**Validation**

- `docker image inspect <app>:<tag>` shows `User: 10001` (backends) / `101` (frontend)

**Preventive measures**

- Pull-through cache in ECR for Docker Hub images
- Pin base image digests

**Scenario-based interview questions**

- **Q:** Why a multi-stage build?
  **A:** Build tools (JDK, Maven, Node) stay in the build stage; the runtime image contains only the JRE/NGINX and the artefact, which shrinks size and attack surface.
- **Q:** Why copy pom.xml before src?
  **A:** Layer caching: dependencies are downloaded only when pom.xml changes, not on every source edit.

---

## 10. AWS OIDC authentication failure

**Workshop use:** Student practice

**Symptoms.** Step "13 AWS authentication (OIDC, no stored keys)" fails.

**Typical error messages**

```text
Could not assume role with OIDC: Not authorized to perform sts:AssumeRoleWithWebIdentity
Credentials could not be loaded, please check your action inputs: Could not load credentials from any providers
Input required and not supplied: role-to-assume
```

**Possible causes**

- Trust policy `sub` does not match `repo:<org>/<repo>:environment:dev` (renamed repo/org, job not in environment dev)
- Job lacks `permissions: id-token: write`
- OIDC provider missing in the account
- Secret AWS_DEPLOY_ROLE_ARN not set in environment dev

**Investigation commands**

```bash
aws iam get-role --role-name banking-gha-deployer --query Role.AssumeRolePolicyDocument
aws iam list-open-id-connect-providers
gh secret list --env dev --repo <org>/<repo>
# CloudTrail: eventName=AssumeRoleWithWebIdentity, errorCode, and the token subject
```

**Root cause identification.** CloudTrail records the rejected AssumeRoleWithWebIdentity with the exact subject GitHub sent; compare it with the trust policy list.

**Resolution**

1. Re-run aws/iam/setup-github-oidc.sh --apply with the correct GITHUB_ORG
2. Add `id-token: write` to the deploy job permissions
3. Set the environment secret

**Validation**

- Step prints the assumed-role ARN `.../banking-gha-deployer/gha-<repo>-<run_id>`

**Preventive measures**

- Keep trust subjects explicit (no org-wide wildcards); test after repository renames

**Scenario-based interview questions**

- **Q:** How does GitHub Actions access AWS without stored keys?
  **A:** The job requests a signed OIDC token; STS validates it against the IAM OIDC provider and the role trust conditions, then returns 1-hour credentials.
- **Q:** Why bind the trust policy to the environment rather than the branch?
  **A:** Environments add protection rules (reviewers, allowed branches) and scope the secret; only jobs that passed them get the matching `sub` claim.

---

## 11. ECR push permission denied

**Workshop use:** Student practice

**Symptoms.** Step "15 Push image to ECR" fails after login succeeded.

**Typical error messages**

```text
denied: User: arn:aws:sts::<acct>:assumed-role/banking-gha-deployer/gha-banking-customer-api-... is not authorized to perform: ecr:InitiateLayerUpload
tag invalid: The image tag '1.0.0-42-a1b2c3d' already exists in the 'banking/customer-api' repository and cannot be overwritten because the repository is immutable
name unknown: The repository with name 'banking/customer-api' does not exist
```

**Possible causes**

- Publish policy missing or restricted to another repository ARN
- Re-running a build that reuses an existing tag
- Repository not created

**Investigation commands**

```bash
aws ecr describe-repositories --repository-names banking/customer-api
aws ecr describe-images --repository-name banking/customer-api --image-ids imageTag=<tag>
aws iam simulate-principal-policy --policy-source-arn <role-arn> --action-names ecr:PutImage --resource-arns <repo-arn>
```

**Root cause identification.** The error text says which: IAM action denied, immutability conflict, or missing repository.

**Resolution**

1. Grant push actions on `arn:aws:ecr:<region>:<acct>:repository/banking/*`
2. Never reuse tags: the build number in the tag makes every build unique
3. Run scripts/create-ecr-repositories.sh

**Validation**

- describe-images returns the new tag and digest

**Preventive measures**

- Tag = version-build-sha; never `latest`

**Scenario-based interview questions**

- **Q:** What problem do immutable tags solve?
  **A:** A tag always refers to the same image digest, so what was scanned/tested is exactly what runs, and rollbacks are deterministic.
- **Q:** How do you test IAM permissions without pushing?
  **A:** aws iam simulate-principal-policy (or IAM policy simulator) for the role, action and resource ARN.

---

## 12. EKS authentication failure

**Workshop use:** Student practice

**Symptoms.** Step "16 EKS authentication" fails or kubectl prints auth errors.

**Typical error messages**

```text
error: You must be logged in to the server (Unauthorized)
An error occurred (AccessDeniedException) when calling the DescribeCluster operation
exec plugin: invalid apiVersion "client.authentication.k8s.io/v1alpha1"
```

**Possible causes**

- No EKS access entry (or aws-auth mapping) for the deploy role
- Role lacks eks:DescribeCluster
- Old AWS CLI generating a deprecated kubeconfig
- Cluster name/region parameter wrong

**Investigation commands**

```bash
aws eks describe-cluster --name $EKS_CLUSTER_NAME --query cluster.status
aws eks list-access-entries --cluster-name $EKS_CLUSTER_NAME
aws eks get-token --cluster-name $EKS_CLUSTER_NAME | jq .status.expirationTimestamp
aws --version
```

**Root cause identification.** Unauthorized = authentication (identity not mapped); AccessDenied on DescribeCluster = IAM policy.

**Resolution**

1. Run aws/eks-access/setup-eks-access.sh (creates the access entry)
2. Add eks:DescribeCluster for the cluster ARN
3. Upgrade AWS CLI v2

**Validation**

- `kubectl get namespace banking-dev` succeeds with the temporary kubeconfig

**Preventive measures**

- Manage access entries as code; validate with scripts/validate-environment.sh

**Scenario-based interview questions**

- **Q:** Difference between authentication and authorisation in EKS?
  **A:** Authentication: IAM identity -> Kubernetes user/group via access entry. Authorisation: Kubernetes RBAC decides what that user/group may do.
- **Q:** Why does the kubeconfig contain no secret?
  **A:** It uses an exec plugin calling `aws eks get-token`, which signs a short-lived token from the current AWS credentials each time.

---

## 13. Kubernetes RBAC forbidden error

**Workshop use:** Student practice

**Symptoms.** Helm or kubectl fails after successful authentication.

**Typical error messages**

```text
Error: UPGRADE FAILED: query: failed to query with labels: secrets is forbidden: User "arn:aws:sts::<acct>:assumed-role/banking-gha-deployer/gha-..." cannot list resource "secrets" in API group "" in the namespace "banking-dev"
pods "customer-api-xyz" is forbidden: User cannot create resource "pods/portforward"
RBAC MISSING : create deployments in namespace banking-dev
```

**Possible causes**

- Role/RoleBinding not applied
- Access entry maps to a different Kubernetes group
- Role lacks a verb/resource (e.g. secrets for Helm storage, pods/portforward for smoke tests)

**Investigation commands**

```bash
kubectl -n banking-dev get role,rolebinding
kubectl auth can-i --list -n banking-dev --as=x --as-group=banking-cicd-deployers
aws eks describe-access-entry --cluster-name $EKS_CLUSTER_NAME --principal-arn <role-arn>
```

**Root cause identification.** The error message names user, verb, resource and namespace exactly; compare with the Role rules.

**Resolution**

1. kubectl apply -f aws/eks-access/cicd-deployer-rbac.yaml
2. Align `--kubernetes-groups` with the RoleBinding subject

**Validation**

- Step "16 EKS authentication" prints "RBAC ok" for every check

**Preventive measures**

- Namespace-scoped Roles only; never cluster-admin for CI

**Scenario-based interview questions**

- **Q:** Why does a Helm deployer need access to Secrets?
  **A:** Helm 3 stores each release revision as a Secret in the release namespace; without it Helm cannot read history or record upgrades.
- **Q:** Why not just give the CI role cluster-admin in a training cluster?
  **A:** A compromised pipeline would own the whole cluster; least privilege limits the blast radius to one namespace and teaches the production pattern.

---

## 14. ImagePullBackOff

**Workshop use:** Student practice

**Symptoms.** Pods stay in ImagePullBackOff / ErrImagePull; Helm --wait times out.

**Typical error messages**

```text
Failed to pull image "...": rpc error: code = NotFound desc = failed to resolve reference
pull access denied ... 403 Forbidden
no basic auth credentials
```

**Possible causes**

- Wrong repository/tag passed to Helm
- Node IAM role lacks ECR read permission
- Image in another region/account
- Nodes have no route to ECR (private subnets without NAT/VPC endpoints)

**Investigation commands**

```bash
kubectl -n banking-dev describe pod -l app.kubernetes.io/name=customer-api | sed -n "/Events/,$p"
aws ecr describe-images --repository-name banking/customer-api --image-ids imageTag=<tag>
scripts/validate-environment.sh   # node role ECR policy check
```

**Root cause identification.** The Events section shows NotFound (tag/repo) vs 403/no credentials (node IAM) vs i/o timeout (network).

**Resolution**

1. Correct image.repository/tag (pipeline sets both)
2. Attach AmazonEC2ContainerRegistryReadOnly (or eks-node-ecr-pull-policy.json) to the node role
3. Add ECR API/DKR + S3 gateway VPC endpoints for private subnets

**Validation**

- kubectl -n banking-dev get pods shows Running 1/1

**Preventive measures**

- rolloutValidate checks the running image; push before deploy; never deploy unpushed tags

**Scenario-based interview questions**

- **Q:** Who pulls the image from ECR: GitHub Actions or Kubernetes?
  **A:** The kubelet on the worker node, using the node IAM role. The workflow credentials are irrelevant to pulls.
- **Q:** ImagePullBackOff only on some nodes - what does that suggest?
  **A:** Different node groups with different IAM roles or subnets (routing/endpoints).

---

## 15. CrashLoopBackOff

**Workshop use:** Student practice

**Symptoms.** Pod starts then restarts repeatedly.

**Typical error messages**

```text
Back-off restarting failed container
Error: Unable to access jarfile / ClassNotFoundException: org.springframework.boot.loader.launch.JarLauncher
java.lang.OutOfMemoryError: Java heap space (exit code 137 OOMKilled)
Read-only file system
```

**Possible causes**

- Application exception at start-up (bad config value)
- Memory limit too low (OOMKilled)
- Writing outside the emptyDir mounts with readOnlyRootFilesystem
- Image built incorrectly

**Investigation commands**

```bash
kubectl -n banking-dev logs deploy/customer-api --previous
kubectl -n banking-dev get pod -l app.kubernetes.io/name=customer-api -o jsonpath="{.items[0].status.containerStatuses[0].lastState}"
kubectl -n banking-dev get configmap customer-api-config -o yaml
```

**Root cause identification.** `--previous` logs show the crash; lastState shows OOMKilled (137) vs Error (1).

**Resolution**

1. Fix the configuration value in values-dev.yaml
2. Raise memory limit / lower dataset size
3. Mount an emptyDir for any path the app writes

**Validation**

- restartCount stays constant; readiness probe passes

**Preventive measures**

- Startup probes, resource sizing from load tests, `-XX:+ExitOnOutOfMemoryError`

**Scenario-based interview questions**

- **Q:** Difference between CrashLoopBackOff and a failing readiness probe?
  **A:** CrashLoopBackOff: the container process exits. Failing readiness: process runs but is removed from Service endpoints; it is not restarted.
- **Q:** Why MaxRAMPercentage instead of -Xmx?
  **A:** The heap follows the container memory limit automatically, so changing the Helm limit resizes the JVM correctly.

---

## 16. Pod Pending

**Workshop use:** Student practice

**Symptoms.** Pods remain Pending; Helm --wait times out.

**Typical error messages**

```text
0/3 nodes are available: 3 Insufficient memory
pod has unbound immediate PersistentVolumeClaims
violates PodSecurity "restricted:latest"
```

**Possible causes**

- Requests exceed free node capacity (many students in one cluster)
- Node selector/taints mismatch
- Pod Security admission rejection (shows as ReplicaSet event, Pod never created)

**Investigation commands**

```bash
kubectl -n banking-dev describe pod <pod> | sed -n "/Events/,$p"
kubectl describe nodes | grep -A5 "Allocated resources"
kubectl -n banking-dev get events --sort-by=.lastTimestamp | tail -20
kubectl -n banking-dev describe rs -l app.kubernetes.io/name=customer-api
```

**Root cause identification.** Scheduler events state the exact unmet constraint.

**Resolution**

1. Lower requests in values-dev.yaml or reduce replicas
2. Remove/adjust nodeSelector/tolerations
3. Fix securityContext to satisfy Pod Security

**Validation**

- kubectl -n banking-dev get pods -o wide shows a node assignment

**Preventive measures**

- Namespace ResourceQuota per student; capacity planning; Cluster Autoscaler/Karpenter

**Scenario-based interview questions**

- **Q:** Is a Pending Pod an application problem?
  **A:** Usually not; it is a scheduling problem (capacity, constraints, admission). The container has not started yet.
- **Q:** How do requests differ from limits?
  **A:** Requests are used for scheduling and guaranteed; limits cap usage (CPU throttled, memory OOM-killed).

---

## 17. Kubernetes DNS resolution failure

**Workshop use:** Student practice

**Symptoms.** account-api returns customerLookup "UNAVAILABLE"; frontend shows 502 for an API; info shows dependency DOWN.

**Typical error messages**

```text
I/O error on GET request for "http://customer-api:8081/...": customer-api: Name or service not known
[error] customer-api.banking-dev.svc.cluster.local could not be resolved (3: Host not found)  (NGINX)
```

**Possible causes**

- Target Service not deployed / different name (fullnameOverride changed)
- Services in different namespaces (short name only works in same namespace)
- NGINX upstream not fully-qualified (NGINX ignores search domains)
- CoreDNS unhealthy

**Investigation commands**

```bash
kubectl -n banking-dev get svc
kubectl -n banking-dev exec deploy/account-api -- nslookup customer-api
kubectl -n banking-dev exec deploy/account-api -- wget -qO- http://customer-api:8081/actuator/health/readiness
kubectl -n kube-system get pods -l k8s-app=kube-dns
kubectl -n banking-dev get configmap frontend-config -o yaml | grep UPSTREAM
```

**Root cause identification.** nslookup from inside the calling Pod proves whether the name resolves; wget proves the Service has working endpoints.

**Resolution**

1. Deploy the dependency / restore the Service name
2. Use <svc>.<namespace>.svc.cluster.local across namespaces
3. Keep the frontend upstreams fully-qualified (values.yaml)
4. Restart/scale CoreDNS

**Validation**

- scripts/validate-deployment.sh DNS section all OK

**Preventive measures**

- Treat Service names as API contracts; smoke tests that exercise service-to-service calls

**Scenario-based interview questions**

- **Q:** Why does `http://customer-api:8081` work from account-api?
  **A:** Pods get /etc/resolv.conf with search domain banking-dev.svc.cluster.local, so CoreDNS resolves the short name to the Service ClusterIP.
- **Q:** Why does the frontend NGINX config use FQDNs?
  **A:** NGINX's runtime resolver does not apply resolv.conf search domains, so short names would not resolve.

---

## 18. Helm deployment failure

**Workshop use:** Student practice

**Symptoms.** Step "17 Helm deploy" fails.

**Typical error messages**

```text
Error: INSTALLATION FAILED: execution error at (customer-api/templates/_helpers.tpl): image.repository is required
Error: UPGRADE FAILED: another operation (install/upgrade/rollback) is in progress
Error: UPGRADE FAILED: context deadline exceeded
YAML parse error on customer-api/templates/deployment.yaml
```

**Possible causes**

- Required value not passed
- Previous helm process killed (release stuck pending-upgrade)
- Pods never became Ready within --timeout
- Template/indentation error

**Investigation commands**

```bash
helm lint helm/customer-api -f helm/customer-api/values-dev.yaml --set image.repository=x --set image.tag=y
helm template customer-api helm/customer-api --debug ...
helm history customer-api -n banking-dev
helm status customer-api -n banking-dev
```

**Root cause identification.** helm history shows release status (deployed/failed/pending-upgrade); lint/template isolate chart errors from cluster errors.

**Resolution**

1. Pass required values
2. Stuck release: `helm rollback customer-api <last-deployed-rev> -n banking-dev`
3. For timeouts investigate Pods (scenarios 14-16, 19)

**Validation**

- helm status customer-api -n banking-dev shows STATUS: deployed

**Preventive measures**

- lint+template before upgrade (step 17); serialise deployments (concurrency group banking-dev-<app>)

**Scenario-based interview questions**

- **Q:** What does `--wait` change?
  **A:** Helm waits until Deployments are rolled out and Pods Ready before marking the release deployed, so failures surface in the pipeline.
- **Q:** How do you resolve "another operation is in progress"?
  **A:** Find why (killed job), then roll back to the last deployed revision (or as a last resort delete the pending release Secret) - never run concurrent deploys.

---

## 19. Readiness probe failure

**Workshop use:** LIVE demonstration

**Symptoms.** Pods Running but 0/1 Ready; Service has no endpoints; rollout never completes.

**Typical error messages**

```text
Readiness probe failed: HTTP probe failed with statuscode: 404
Readiness probe failed: Get "http://10.0.1.23:8081/actuator/health/readiness": context deadline exceeded
```

**Possible causes**

- Wrong probe path/port (simulated with FAILURE_SIMULATION=bad-readiness-probe)
- App still seeding data and timeout too short
- Dependency check in readiness making it fail

**Investigation commands**

```bash
kubectl -n banking-dev describe pod -l app.kubernetes.io/name=customer-api | grep -A3 Readiness
kubectl -n banking-dev port-forward deploy/customer-api 18081:8081 & curl -s localhost:18081/actuator/health/readiness
kubectl -n banking-dev get endpoints customer-api
```

**Root cause identification.** Calling the probe URL yourself shows whether the path is wrong (404) or slow.

**Resolution**

1. Correct readinessProbe.path in values.yaml
2. Use the startup probe for slow starts rather than huge initial delays

**Validation**

- Endpoints list the Pod IP; rollout status completes

**Preventive measures**

- Probe paths are tested in unit tests (kubernetesProbesAreExposed)

**Scenario-based interview questions**

- **Q:** What happens to traffic when readiness fails?
  **A:** The Pod is removed from Service endpoints; with maxUnavailable 0 the old Pods keep serving, so users see no outage.
- **Q:** Why a separate startup probe?
  **A:** It protects slow-starting JVMs from liveness restarts during start-up without delaying failure detection afterwards.

---

## 20. Smoke test failure

**Workshop use:** LIVE demonstration

**Symptoms.** Step "19 Smoke test" fails although rollout succeeded.

**Typical error messages**

```text
[smoke][customer-api] FAIL: /api/v1/customers/CUST000001 did not return '"customerId":"CUST000001"' after 10 attempts
error: unable to forward port because pod is not running
Unable to listen on port 18081
```

**Possible causes**

- Functional regression (simulated with FAILURE_SIMULATION=empty-dataset)
- Port-forward RBAC missing
- Local port in use on a shared self-hosted runner (parallel jobs)

**Investigation commands**

```bash
cat /tmp/smoke-pf-customer-api.log
kubectl -n banking-dev port-forward svc/customer-api 18081:8081
curl -s localhost:18081/api/v1/info | jq .dataset
ss -ltnp | grep 1808
```

**Root cause identification.** /api/v1/info dataset counts of 0 prove the data-disabled simulation; port-forward log shows RBAC/port errors.

**Resolution**

1. Fix the configuration/regression and redeploy (pipeline already rolled back)
2. Grant pods/portforward
3. Avoid concurrent jobs on one runner or change local port

**Validation**

- scripts/smoke-test.sh --app customer-api passes

**Preventive measures**

- Smoke tests assert business data, not only /health

**Scenario-based interview questions**

- **Q:** Health checks passed but the smoke test failed. How?
  **A:** Health only proves the process is alive and ready; the smoke test proves real functionality (here: the dataset) works.
- **Q:** Why run smoke tests through port-forward?
  **A:** The services are ClusterIP-only (no public exposure); port-forward reaches them through the authenticated Kubernetes API.

---

## 21. Failed deployment rollback

**Workshop use:** LIVE demonstration

**Symptoms.** Run FAILED and step "20 Rollback on failure" shows rollback output, or the rollback itself fails.

**Typical error messages**

```text
Rolling back customer-api to revision 7
Error: release has no 7 version
First installation failed - nothing to roll back to
ROLLBACK FAILED: ... follow 19-ROLLBACK-PROCEDURE.md
```

**Possible causes**

- Expected behaviour after a failed deploy (automatic rollback)
- History pruned (--history-max) beyond the target revision
- First install has no previous revision

**Investigation commands**

```bash
helm history customer-api -n banking-dev
kubectl -n banking-dev rollout history deploy/customer-api
kubectl -n banking-dev get deploy customer-api -o jsonpath="{.spec.template.spec.containers[0].image}"
```

**Root cause identification.** helm history shows which revision is deployed and which failed; the running image confirms what users get.

**Resolution**

1. Manual rollback: `helm rollback customer-api <rev> -n banking-dev --wait`
2. First install failure: fix and redeploy, or `helm uninstall customer-api -n banking-dev`

**Validation**

- Previous image running; smoke test passes; helm status deployed

**Preventive measures**

- Keep --history-max >= 10; rehearse rollbacks (Lab 40/41)

**Scenario-based interview questions**

- **Q:** Does `helm rollback` restore the old revision number?
  **A:** No, it creates a NEW revision whose manifests equal the target revision - history stays append-only and auditable.
- **Q:** What does a rollback NOT undo here?
  **A:** Data changes (H2 is in-memory and recreated anyway) and pushed images; in production database migrations need their own backward-compatible strategy.

---

## 22. Workflow not triggered

**Workshop use:** Student practice

**Symptoms.** Pushing or merging to main does not start "CI/CD" (or a manual run button is missing).

**Typical error messages**

```text
No run appears in the Actions tab
This workflow does not exist on the default branch (Run workflow button missing)
Workflow run was skipped: paths-ignore
```

**Possible causes**

- Only *.md files changed (paths-ignore)
- Actions disabled for the repository/organisation, or the action is not allow-listed
- Workflow file not on the default branch / YAML syntax error
- Push made with GITHUB_TOKEN from another workflow (does not trigger new runs)

**Investigation commands**

```bash
gh workflow list --repo <org>/<repo>
actionlint .github/workflows/ci-cd.yml
# Settings > Actions > General: allowed actions and workflows
git log -1 --name-only
```

**Root cause identification.** Actions tab + gh workflow list show whether GitHub registered the workflow; actionlint catches YAML errors that silently disable it.

**Resolution**

1. Commit a code change (not only docs) or run workflow_dispatch
2. Enable Actions / allow-list the used actions
3. Fix YAML errors and merge to main

**Validation**

- `gh run list --workflow ci-cd.yml` shows the new run "push"

**Preventive measures**

- actionlint in PR checks; document trigger rules

**Scenario-based interview questions**

- **Q:** Why can a manual run button be missing?
  **A:** workflow_dispatch workflows must exist on the default branch before GitHub offers the button.
- **Q:** Push trigger vs workflow_dispatch vs pull_request?
  **A:** push deploys main; pull_request validates proposed changes without secrets for forks; workflow_dispatch allows parameterised manual runs.

---
