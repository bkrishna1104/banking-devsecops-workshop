# 21 - Instructor Guide

## Workshop at a glance (7 x 60 min)

| Hour | Theme | Labs | Live demos | Key message |
|---|---|---|---|---|
| 01 | Project setup | 01-06 | architecture tour, pre-flight | "Know the system and the boundaries before automating" |
| 02 | Continuous Integration | 07-12 | broken test (Lab 09) | "Reports first, then enforce" |
| 03 | DevSecOps | 13-18 | quality gate fail, Gitleaks leak, Trivy | "Gates before images: vulnerable code never ships" |
| 04 | Docker and ECR | 19-24 | immutable tag rejection | "Small, non-root, traceable, immutable" |
| 05 | Continuous Deployment | 25-31 | Pod Security rejection, readiness gating | "Deploy is not done until it is validated" |
| 06 | Multi-service pipelines | 32-36 | diff of the four workflows + drift check | "Consistency is a deliberate practice, not luck" |
| 07 | End-to-end automation | 37-41 | PR -> required checks -> merge -> deploy, failure + auto rollback, rollback workflow | "Fast and safe are the same pipeline" |

Each hour: about 10 min concept, about 45 min labs, about 5 min recap/Q&A. Lab minutes total about 50 per hour.

## Prepared BEFORE the workshop (not live)

| Item | How | Time |
|---|---|---|
| Self-hosted runner (only for private EKS/SonarQube) | `sudo scripts/install-runner-tools.sh` + register runner | 15 min |
| GitHub OIDC provider + deploy role | `GITHUB_ORG=<org> aws/iam/setup-github-oidc.sh --apply` | 10 min |
| Access entry, namespace, RBAC | `aws/eks-access/setup-eks-access.sh` | 5 min |
| ECR repositories | `scripts/create-ecr-repositories.sh` | 2 min |
| Variables, secrets, environment `dev`, allowed actions | 08-GITHUB-ACTIONS-SETUP.md | 20 min |
| SonarQube token | 08-GITHUB-ACTIONS-SETUP.md section 6 | 5 min |
| Dry run of all 4 pipelines (warms Maven/npm/Trivy caches, pulls base images) | run each job once | 30 min |
| Student access (GitHub org/team with write access, read-only kube access group `banking-students`) | GitHub org + your IdP | - |
| Mirror base images to ECR if Docker Hub is rate limited | ECR pull-through cache | optional |

Performed **LIVE** by students: everything in the labs (secrets/variables walkthrough, workflow runs, pull requests, failures, deploys, onboarding, branch protection, rollback).

## Shared-cluster strategy

- **Single namespace for the class (default)**: students take turns deploying, or each team owns one service. The deploy job's concurrency group `banking-dev-<app>` prevents collisions.
- **Namespace per student (optional)**: `banking-dev-<name>`. Apply namespace + RBAC per student, set `K8S_NAMESPACE: banking-dev-<name>` in each workflow's `env` block (and add the student repos to the OIDC trust subjects)'s environment block, and use separate ECR repositories or a tag prefix. More capacity is needed (about 0.4 vCPU / 1.3 GiB per student stack).

## Demo scripts

**Quality gate failure (Lab 15).** Before class, create gate "Course-Strict" (Coverage < 95% = error). Assign it to banking-customer-api live, run the workflow and show the run page: red "07 Quality gate", skipped steps after it. Reassign "Sonar way" and re-run.

**Secret leak (Lab 16).** Use the fictitious payment-gateway key from the lab (recent Gitleaks versions ignore AWS's documented example keys). Emphasise rotation over deletion, and show `--redact` in the report.

**Immutable tag (Lab 24).** Push busybox under an existing tag. The error message is the teaching point.

**Failure + rollback (Lab 40).** Run with input `failure_simulation=empty-dataset` first: it is fast, the Pods are healthy, the smoke test catches it, and the rollback takes about 1 min. Then `bad-readiness-probe`: Helm waits 3 min (fill the time by explaining `maxUnavailable: 0`, so the old Pod keeps serving, which you can show in the UI meanwhile).

## Timing risks and mitigations

| Risk | Mitigation |
|---|---|
| First Maven/npm build slow (dependency download) | dry run beforehand: setup-java/setup-node caches are then warm for the class |
| Trivy DB download on every run | trivy-action caches the DB between runs; on self-hosted runners pre-run `trivy image --download-db-only` |
| Docker Hub rate limits | ECR pull-through cache, `--build-arg MAVEN_IMAGE=<ecr-mirror>` |
| JVM start-up on small nodes | startup probe allows 5 min; reduce dataset (`BANKING_DATA_*`) in values-dev.yaml |
| SonarQube not reachable from GitHub-hosted runners | self-hosted runner in the VPC, or allow-list GitHub runner egress |
| Private EKS endpoint / internal SonarQube not reachable from hosted runners | self-hosted runner in the VPC (`BANKING_RUNNER`) |

## Assessment ideas

Final demo (Lab 41) rubric: explains each gate (25%), shows traceability from running Pod to commit (25%), performs a rollback and verifies it (25%), answers two scenario questions from 22-INTERVIEW-QUESTIONS.md (25%).

## End of course

`scripts/cleanup.sh` removes releases. `--delete-namespace --delete-ecr --delete-access` removes all project resources. The IAM role is removed manually. The cluster, VPC and nodes are never touched.

See also `instructor-guide/` for the minute-by-minute run sheet and the preparation checklist.
