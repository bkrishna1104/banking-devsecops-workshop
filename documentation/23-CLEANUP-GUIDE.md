# 23 - Cleanup Guide

## Principle

Remove **only project-specific resources**. The script refuses system namespaces, requires the `banking-` prefix, and deletes ECR repositories only when tagged `Project=banking-training`.

**Never deleted:** the EKS cluster, node groups/worker nodes, VPC, subnets, security groups, NAT/VPC endpoints, the GitHub organisation/runners and SonarQube, CoreDNS/add-ons, other namespaces.

## Levels

| When | Command | Removes |
|---|---|---|
| Between labs / reset | `scripts/cleanup.sh` | the 4 Helm releases (and their Secrets, ConfigMaps, Services, Deployments) in banking-dev, plus leftover Helm test Pods |
| End of course | `scripts/cleanup.sh --delete-namespace --delete-ecr` | above + namespace (incl. RBAC) + 4 ECR repositories **with all images** |
| Full removal | `... --delete-access` + manual IAM commands below | above + EKS access entry |
| Local laptop | `scripts/cleanup.sh --local` | docker compose stack + local banking images |

Add `--yes` for non-interactive use. Otherwise type `cleanup` to confirm.

```bash
export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks
scripts/cleanup.sh --delete-namespace --delete-ecr --delete-access
# IAM (manual, deliberate):
aws iam delete-role-policy --role-name banking-gha-deployer --policy-name banking-ecr-eks-deploy
aws iam delete-role --role-name banking-gha-deployer
# Delete the GitHub OIDC provider ONLY if no other repository/role in the account uses it:
# aws iam delete-open-id-connect-provider --open-id-connect-provider-arn arn:aws:iam::<acct>:oidc-provider/token.actions.githubusercontent.com
```

## GitHub and SonarQube

- Delete the environment `dev` (removes `AWS_DEPLOY_ROLE_ARN`), repository secrets (`SONAR_TOKEN`, `SLACK_WEBHOOK_URL`) and course variables.
- Remove self-hosted runners (Settings > Actions > Runners > Remove, then `./config.sh remove` on the host).
- SonarQube: delete projects `banking-*` and the course quality gate.
- Runners (self-hosted): `docker system prune -af` and `rm -rf ~/.cache/trivy` if disk space is needed.

## GitHub

Archive or delete the four repositories (this also deletes their workflow runs and artifacts).

## Verify

```bash
helm -n banking-dev list 2>/dev/null                          # nothing (or namespace not found)
kubectl get ns banking-dev                                    # NotFound after --delete-namespace
aws ecr describe-repositories --query "repositories[?starts_with(repositoryName,'banking/')]"   # []
aws eks list-access-entries --cluster-name $EKS_CLUSTER_NAME  # no banking-gha-deployer
kubectl get nodes                                              # cluster untouched, nodes Ready
```

## Cost note

The remaining project cost after cleanup is zero. While running, the cost is limited to ECR storage (lifecycle-limited) and the shared nodes the cluster already pays for.
