# Instructor Preparation Checklist

Complete **at least one working day before** the workshop. Everything listed here is **prepared in advance**. Everything in the labs is done **live**.

## T-7 days

- [ ] Confirm the existing EKS cluster version (>= 1.28), auth mode, and spare capacity (>= 2 vCPU / 4 GiB per concurrent stack)
- [ ] Confirm worker node role has ECR pull permission (`scripts/validate-environment.sh`)
- [ ] Confirm GitHub Actions is enabled for the organisation, the used actions are allowed, and environments are available for the repositories
- [ ] Decide runner type: hosted (EKS endpoint + SonarQube reachable from the internet) or self-hosted in the VPC
- [ ] Decide namespace strategy (shared `banking-dev` or per-student) - 21-INSTRUCTOR-GUIDE.md
- [ ] Create GitHub organisation/teams for students

## T-3 days

- [ ] Self-hosted only: `sudo scripts/install-runner-tools.sh` and register runner `banking-runner`; `scripts/preflight-check.sh` exits 0
- [ ] `GITHUB_ORG=<org> aws/iam/setup-github-oidc.sh --apply`
- [ ] `aws/eks-access/setup-eks-access.sh`
- [ ] `scripts/create-ecr-repositories.sh`
- [ ] Variables, `SONAR_TOKEN`, environment `dev` with `AWS_DEPLOY_ROLE_ARN` set in all four repositories
- [ ] SonarQube token created; course quality gate "Course-Strict" created (for Lab 15)
- [ ] Optional: ECR pull-through cache for Docker Hub; `trivy image --download-db-only` on self-hosted runners

## T-1 day (full dry run)

- [ ] Push the four repositories to a **staging** org; `python3 validation/check_workflow_drift.py .` exits 0
- [ ] Run all four ci-cd.yml workflows with deploy=true; all green; note timings
- [ ] `scripts/validate-deployment.sh` = DEPLOYMENT VALID; `scripts/smoke-test.sh` passes
- [ ] Run with input `failure_simulation=empty-dataset` and confirm automatic rollback; run rollback.yml once
- [ ] Log in as a student test account: can run workflows and open PRs, read-only `kubectl` (group `banking-students`), port-forward works
- [ ] `scripts/cleanup.sh` (releases only) so students start from an empty namespace
- [ ] Prepare fallback screenshots/run logs for Hours 5-7

## Day of the workshop (30 min before)

- [ ] Runners available (self-hosted: online and idle, disk > 30% free)
- [ ] `kubectl get nodes` all Ready; `helm -n banking-dev list` empty
- [ ] SonarQube status UP; GitHub reachable; the deploy role can be assumed (manual run with deploy=true)
- [ ] Projector: architecture/README.md open; Lab manual link shared with students
