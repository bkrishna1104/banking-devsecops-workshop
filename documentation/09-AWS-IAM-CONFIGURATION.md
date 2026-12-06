# 09 - AWS IAM Configuration (GitHub OIDC)

Diagram: [6 - GitHub Actions to AWS authentication](../architecture/06-github-actions-to-aws-oidc-flow.mmd).

## Five identities - keep them apart

| Identity | What it is | Permissions | Configured in |
|---|---|---|---|
| **GitHub Actions workload identity** | OIDC token issued by GitHub per job (`sub = repo:<org>/<repo>:environment:dev`) | none in AWS by itself | `permissions: id-token: write` in the deploy job |
| **Deploy role** `banking-gha-deployer` | Role assumed with `sts:AssumeRoleWithWebIdentity` (1h session) | ECR auth token; push/pull on `banking/*`; `eks:DescribeCluster` on ONE cluster | `aws/iam/cicd-deploy-role-permissions.json`; trust: `banking-gha-deployer-trust-policy.json` |
| **EKS cluster access** | Access entry: deploy role -> Kubernetes group `banking-cicd-deployers` (no EKS access policy) | authentication only | `aws/eks-access/setup-eks-access.sh` |
| **Kubernetes RBAC** | Role + RoleBinding in `banking-dev` for that group | deploy resources in banking-dev only | `aws/eks-access/cicd-deployer-rbac.yaml` |
| **EKS worker node identity** | Node group IAM role | ECR pull | existing node group (`eks-node-ecr-pull-policy.json` = least-privilege alternative) |
| **Application workload identity** | ServiceAccount per service, token not mounted | none - apps call no AWS APIs; IRSA/Pod Identity ready | Helm `serviceAccount` |

A common interview trap: **GitHub Actions never pulls images on the cluster**. The kubelet pulls them with the *node* role.

## How OIDC works here

1. The deploy job declares `permissions: id-token: write` and `environment: dev`.
2. `aws-actions/configure-aws-credentials` requests a JWT from GitHub's OIDC provider. Its claims include `aud: sts.amazonaws.com`, `sub: repo:<org>/banking-customer-api:environment:dev`, `repository`, `ref` and `run_id`.
3. It calls `sts:AssumeRoleWithWebIdentity` for `banking-gha-deployer` with session name `gha-<repo>-<run_id>`.
4. The IAM trust policy checks the issuer (`token.actions.githubusercontent.com`), the audience and the **exact subject list** (four repositories, environment `dev` only).
5. Temporary credentials (1h) are exported to the job's environment and masked. They disappear when the job ends.

**No access key exists anywhere**: not in GitHub secrets, not on runners, not in code. Pull-request runs, other branches and other repositories cannot assume the role. Combined with the environment's "deployment branches: main" rule, only `main` can deploy.

### Trust policy (`aws/iam/banking-gha-deployer-trust-policy.json`, placeholders rendered by the setup script)

```json
"Principal": {"Federated": "arn:aws:iam::${AWS_ACCOUNT_ID}:oidc-provider/token.actions.githubusercontent.com"},
"Action": "sts:AssumeRoleWithWebIdentity",
"Condition": {
  "StringEquals": {
    "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
    "token.actions.githubusercontent.com:sub": [
      "repo:${GITHUB_ORG}/banking-customer-api:environment:dev", "... (four repositories)"
    ]}}
```

Avoid wildcards such as `repo:<org>/*`: any repository in the organisation could then deploy.

## Policies

| File | Purpose | Notes |
|---|---|---|
| `cicd-ecr-auth-policy.json` | `ecr:GetAuthorizationToken` | must be `Resource: "*"` |
| `cicd-ecr-publish-policy.json` | push/pull/describe on `repository/banking/*` | no create/delete |
| `cicd-eks-discovery-policy.json` | `eks:DescribeCluster` on one cluster ARN | needed by `aws eks update-kubeconfig` |
| `cicd-deploy-role-permissions.json` | the three above combined (inline policy of the deploy role) | |
| `banking-gha-deployer-trust-policy.json` | OIDC trust: four repos, environment `dev` | |
| `ecr-repository-admin-policy.json` | for whoever runs `create-ecr-repositories.sh` / `cleanup.sh --delete-ecr` | not given to CI |
| `eks-node-ecr-pull-policy.json` | least-privilege node pull policy | |

## Setup

```bash
export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks GITHUB_ORG=<org-or-user>
aws/iam/setup-github-oidc.sh            # dry run: prints rendered policies + commands
aws/iam/setup-github-oidc.sh --apply    # creates OIDC provider (if missing), role, inline policy
```

Then store the role ARN as environment secret `AWS_DEPLOY_ROLE_ARN` in each repository (08-GITHUB-ACTIONS-SETUP.md).

## Validation

```bash
aws iam get-role --role-name banking-gha-deployer --query 'Role.AssumeRolePolicyDocument' --output json
aws iam simulate-principal-policy --policy-source-arn arn:aws:iam::<acct>:role/banking-gha-deployer \
  --action-names ecr:PutImage ecr:DeleteRepository \
  --resource-arns arn:aws:ecr:$AWS_REGION:<acct>:repository/banking/customer-api \
  --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output table   # PutImage allowed, Delete denied
# CloudTrail: eventName=AssumeRoleWithWebIdentity, userIdentity.userName = repo:<org>/<repo>:environment:dev
```

## Failures

`Not authorized to perform sts:AssumeRoleWithWebIdentity` (wrong subject, missing environment, missing `id-token: write`, or provider missing) is scenario 10. Push denied is scenario 11. `Unauthorized` from Kubernetes is scenario 12.

## Production best practices

- Never `AdministratorAccess` or `AmazonEKSClusterAdminPolicy` for CI.
- One role per environment (`banking-gha-deployer-dev`, `-prod`), each trusting only its own GitHub environment. Use required reviewers on production environments.
- Add claim conditions such as `job_workflow_ref` (reusable workflows) or `repository_owner_id` for stronger binding.
- Use IAM Access Analyzer to validate policies and detect unused permissions.
