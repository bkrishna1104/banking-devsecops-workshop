# 08 - GitHub Actions Setup

Nothing in this document stores a secret in Git. The `gh` commands are equivalent to the UI steps (Settings > Secrets and variables / Environments).

## 1. Repositories

Create and push `banking-customer-api`, `banking-account-api`, `banking-transaction-api` and `banking-frontend` (QUICKSTART section 4). Each contains `.github/workflows/ci-cd.yml` and `rollback.yml`.

Organisation settings > Actions > General:
- Allow GitHub Actions (or allow-list the actions listed in 07-PREREQUISITES.md).
- Workflow permissions: **Read repository contents** (the workflows request anything more explicitly).
- Artifact and log retention: e.g. 30 days.

## 2. Variables (non-secret configuration)

Set at **organisation** level (shared by the four repos) or per repository:

| Variable | Example | Used for |
|---|---|---|
| `BANKING_AWS_REGION` | `ap-south-1` | ECR/EKS region |
| `BANKING_EKS_CLUSTER` | `banking-training-eks` | existing cluster name |
| `SONAR_HOST_URL` | `https://sonarqube.internal.example.com` | SonarQube server |
| `BANKING_RUNNER` | `banking-runner` (optional) | self-hosted runner label; default `ubuntu-24.04` |

```bash
ORG=<org>
for r in banking-customer-api banking-account-api banking-transaction-api banking-frontend; do
  gh variable set BANKING_AWS_REGION  --repo $ORG/$r --body ap-south-1
  gh variable set BANKING_EKS_CLUSTER --repo $ORG/$r --body banking-training-eks
  gh variable set SONAR_HOST_URL      --repo $ORG/$r --body https://<sonarqube>
done
```

## 3. Secrets

| Secret | Scope | Content |
|---|---|---|
| `SONAR_TOKEN` | repository (or org) | SonarQube analysis token |
| `AWS_DEPLOY_ROLE_ARN` | **environment `dev`** | `arn:aws:iam::<account>:role/banking-gha-deployer` |
| `SLACK_WEBHOOK_URL` | repository (optional) | incoming webhook for notifications |

```bash
gh secret set SONAR_TOKEN --repo $ORG/$r                         # prompts for the value
gh secret set AWS_DEPLOY_ROLE_ARN --env dev --repo $ORG/$r       # environment-scoped
```

The role ARN is not secret in itself. Storing it as an environment secret keeps account-specific identifiers out of Git and makes it readable **only** by jobs that run in the `dev` environment.

## 4. Environment `dev` (Settings > Environments > New environment)

| Setting | Value | Why |
|---|---|---|
| Name | `dev` | must match `environment: name: dev` and the OIDC trust subject `repo:<org>/<repo>:environment:dev` |
| Deployment branches | Selected branches: `main` | a feature branch can never assume the deploy role |
| Required reviewers | optional (e.g. instructor) | approval gate demo; not needed for DEV |
| Wait timer | optional | |
| Environment secret | `AWS_DEPLOY_ROLE_ARN` | |

## 5. Branch protection for `main` (recommended, Lab 37)

Require a pull request, and require the status check **"Build, test and security gates"**. Optionally require linear history and signed commits. Every change then passes all gates before it can reach `main` and deploy.

## 6. SonarQube

Create an analysis token (user or project token) and store it as `SONAR_TOKEN`. The quality gate action polls the server, so **no webhook is required**. Projects are created on first analysis: `banking-customer-api`, `banking-account-api`, `banking-transaction-api`, `banking-frontend`.

## 7. Self-hosted runner (only for private endpoints)

1. `sudo RUNNER_USER=runner scripts/install-runner-tools.sh` on an EC2 instance in the VPC.
2. Settings > Actions > Runners > New self-hosted runner (repository or organisation runner group). Follow the shown `config.sh` commands with `--labels banking-runner`, then `./svc.sh install && ./svc.sh start`.
3. Set variable `BANKING_RUNNER=banking-runner`.
4. Use **ephemeral** runners (`--ephemeral`) or the Actions Runner Controller in production so no state leaks between jobs.

## Validation

- Actions tab > "customer-api CI/CD" > Run workflow with `deploy: false`. Jobs `build-and-scan` and `notify` are green, and `deploy` is skipped.
- A run with `deploy: true` shows "Publish and deploy to DEV" with the environment `dev` badge and an active deployment in the repository's Environments panel.
- The job summary shows the image tag, push digest and pipeline result table.

## Production best practices

Pin actions to full commit SHAs and update them with Dependabot (`.github/dependabot.yml` with `package-ecosystem: github-actions`). Use organisation-level variables and runner groups. Keep `GITHUB_TOKEN` read-only by default. Use separate environments (dev/test/prod) with reviewers and separate IAM roles. Never pass untrusted input (PR titles, branch names) directly into `run:` scripts. Consider **reusable workflows** once the number of services grows (14-PIPELINE-STANDARDISATION.md).
