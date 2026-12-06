# 13 - The GitHub Actions Workflow Explained

Reference file: `banking-customer-api/.github/workflows/ci-cd.yml`. All four repositories use the same structure (differences: 14-PIPELINE-STANDARDISATION.md). The step contract is in 06-CICD-ARCHITECTURE.md. This document explains the **GitHub Actions mechanics**.

## Top-level structure

```yaml
name: customer-api CI/CD
on: { push: {branches: [main]}, pull_request: {branches: [main]}, workflow_dispatch: {inputs: ...} }
permissions: { contents: read }                 # least-privilege GITHUB_TOKEN
concurrency: { group: ci-cd-<ref>, cancel-in-progress: <PRs only> }
env: { APP_NAME, APP_PORT, ECR_REPOSITORY, K8S_NAMESPACE, HELM_*, AWS_REGION, tool versions, ... }
defaults: { run: { shell: bash --noprofile --norc -euo pipefail {0} } }
jobs:
  build-and-scan:  steps 01-12, no cloud credentials, outputs image_tag
  deploy:          needs build-and-scan; environment dev; OIDC; concurrency banking-dev-<app>; steps 13-20, 22
  notify:          needs both; if: always(); step 21
```

## Element by element

| Element | Explanation |
|---|---|
| `on.push` with `paths-ignore: ['**/*.md']` | Documentation-only commits do not rebuild or redeploy |
| `on.pull_request` | Runs build and all gates on every PR; `deploy` is skipped, so PRs never touch AWS |
| `on.workflow_dispatch.inputs` | The "Run workflow" form; typed inputs (boolean, choice) read with `inputs.x` |
| `${{ inputs.x \|\| 'default' }}` in `env` | Inputs are empty for push/PR events, so every input has an expression fallback |
| `permissions` | Scopes the automatic `GITHUB_TOKEN`; `id-token: write` only in `deploy` enables OIDC |
| `concurrency` (workflow) | One run per ref; PR runs superseded by newer commits are cancelled |
| `concurrency` (deploy job, `banking-dev-<app>`) | Serialises deployments and manual rollbacks of the same service; `cancel-in-progress: false` never kills a running Helm upgrade |
| `env` (workflow) | Variables declared at the top; `vars.*` = repository/org variables (non-secret) |
| `defaults.run.shell` | Every `run:` uses bash with `-euo pipefail`: stop on errors, unset variables and failed pipes |
| `runs-on: ${{ vars.BANKING_RUNNER \|\| 'ubuntu-24.04' }}` | Hosted runner by default; self-hosted label when configured |
| `timeout-minutes` | Per job and per step (quality gate); stuck runs are cancelled |
| `outputs` + `needs` | `build-and-scan` publishes `image_tag`; `deploy` reads `needs.build-and-scan.outputs.image_tag` |
| `$GITHUB_OUTPUT`, `$GITHUB_ENV`, `$GITHUB_STEP_SUMMARY` | Step outputs, variables for later steps, Markdown job summary |
| `continue-on-error: true` + `steps.tests.outcome` | Unit tests may fail without stopping the job, so reports are published; the next step then fails the job explicitly |
| `if: always()` / `if: failure()` | Report, cleanup, rollback and notify steps that must run after failures |
| `environment: dev` | Environment-scoped secrets, protection rules, deployment history; changes the OIDC `sub` claim to `...:environment:dev` |
| `secrets.*` | Masked in logs; available to steps only via `env:`/`with:` |
| `actions/upload-artifact` / `download-artifact` | Moves the scanned image (`docker save`) from the build job to the deploy job, so the exact scanned bits are deployed |
| `::error::`, `::warning::`, `::notice::`, `::add-mask::` | Workflow commands: annotations in the UI; masking of values such as the account ID |

## Security rules applied

- Untrusted event data (PR titles, branch names) is **never** interpolated into `run:` scripts with `${{ }}`. Values are passed through `env:` (actionlint checks this).
- Secrets are passed through `env:` and expanded by the shell, never echoed.
- No `pull_request_target`. Forked PRs get no secrets and cannot deploy.
- Third-party actions are pinned to release tags. In production, pin them to commit SHAs.

## Moving data between steps and jobs

| Need | Mechanism |
|---|---|
| Value for later steps in the same job | `echo "NAME=value" >> "$GITHUB_ENV"` |
| Value for another job | step `id` + `echo "k=v" >> "$GITHUB_OUTPUT"`, job `outputs`, then `needs.<job>.outputs.k` |
| Files for another job | `upload-artifact` / `download-artifact` |

## Validate a workflow

```bash
actionlint .github/workflows/*.yml                                   # syntax, expressions, action inputs, shellcheck of run:
check-jsonschema --builtin-schema vendor.github-workflows .github/workflows/*.yml
gh workflow run ci-cd.yml -f deploy=false && gh run watch           # real run without deployment
```

## Common failures

Unknown action input means checking the action's README for the pinned version. `Resource not accessible by integration` means a missing `permissions:` entry (e.g. `checks: write`). An empty `secrets.AWS_DEPLOY_ROLE_ARN` means the job is not running in environment `dev`, or the secret is not set there. The OIDC error `Not authorized to perform sts:AssumeRoleWithWebIdentity` is scenario 10.
