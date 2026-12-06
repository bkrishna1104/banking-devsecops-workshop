# 07 - Prerequisites

## Existing infrastructure (must already exist - not created by this project)

| Item | Requirement | Check |
|---|---|---|
| AWS account + region | e.g. `ap-south-1` | `aws sts get-caller-identity` |
| Amazon EKS cluster | Kubernetes >= 1.28, ACTIVE, auth mode `API` or `API_AND_CONFIG_MAP` (or aws-auth ConfigMap) | `aws eks describe-cluster --name $EKS_CLUSTER_NAME` |
| Worker nodes | >= 2 vCPU / 4 GiB free for the 4 services; node role with `AmazonEC2ContainerRegistryReadOnly` | `scripts/validate-environment.sh` |
| Networking | Nodes reach ECR (NAT or ECR/S3 VPC endpoints); the runner reaches the EKS API endpoint | `kubectl get nodes` from the runner |
| SonarQube | >= 9.9 LTA reachable from the runner (no webhook needed: the quality gate action polls) | `curl $SONAR_HOST_URL/api/system/status` |
| GitHub | Organisation (or user) with GitHub Actions enabled; 4 repositories; environments available (public repos, or a plan that supports environments for private repos) | Settings > Actions |

## Runner choice

| Option | When | Setup |
|---|---|---|
| GitHub-hosted `ubuntu-24.04` (default) | EKS API endpoint public (ideally restricted by CIDR), SonarQube internet-reachable | nothing |
| Self-hosted runner in the VPC | private EKS endpoint / internal SonarQube | `sudo scripts/install-runner-tools.sh`, register with label `banking-runner`, set variable `BANKING_RUNNER=banking-runner` |

The workflows install their own Java 21, Node 22, kubectl 1.31 and Helm 3.16. Trivy and Gitleaks run through an action/container. A self-hosted runner needs only Docker, AWS CLI v2, git, jq, curl, unzip and gzip.

## GitHub Actions used (pinned to release tags - pin to commit SHAs in production)

`actions/checkout@v4`, `actions/setup-java@v4`, `actions/setup-node@v4`, `actions/upload-artifact@v4`, `actions/download-artifact@v4`, `mikepenz/action-junit-report@v5`, `SonarSource/sonarqube-scan-action@v5`, `SonarSource/sonarqube-quality-gate-action@v1.1.0`, `aquasecurity/trivy-action@v0.36.0`, `aws-actions/configure-aws-credentials@v4`, `aws-actions/amazon-ecr-login@v2`, `azure/setup-kubectl@v4`, `azure/setup-helm@v4`. If your organisation restricts actions, allow-list these (Settings > Actions > General).

## Workstation (instructor and students)

Git, a browser, optional GitHub CLI `gh`. For the local labs: Java 21 + Maven 3.9, Node 22, Docker. For cluster labs: AWS CLI v2, kubectl, Helm (or a cloud shell provided by the instructor).

## Network endpoints the runner must reach

`github.com` and `*.actions.githubusercontent.com`, `repo.maven.apache.org`, `registry.npmjs.org`, Docker Hub (or an ECR pull-through cache), `ghcr.io` (Gitleaks image, Trivy DB), `*.amazonaws.com` (STS, ECR, EKS), the EKS API endpoint, and the SonarQube URL.

## Pre-workshop checklist

- [ ] OIDC provider + deploy role created (`aws/iam/setup-github-oidc.sh --apply`)
- [ ] EKS access entry, namespace and RBAC applied (`aws/eks-access/setup-eks-access.sh`)
- [ ] ECR repositories created (`scripts/create-ecr-repositories.sh`)
- [ ] Four repositories pushed; environment `dev` + secrets/variables configured (08-GITHUB-ACTIONS-SETUP.md)
- [ ] `python3 validation/check_workflow_drift.py .` exits 0
- [ ] One full dry run of all four workflows completed by the instructor
