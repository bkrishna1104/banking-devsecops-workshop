# 11 - EKS Access Configuration

## Authentication vs authorisation in EKS

1. **Authentication (who are you?)**. kubectl sends a token from `aws eks get-token` (a pre-signed STS GetCallerIdentity URL). EKS resolves the IAM principal and looks it up in **access entries** (or the legacy `aws-auth` ConfigMap). The result is a Kubernetes username plus groups.
2. **Authorisation (what may you do?)**. Kubernetes **RBAC** evaluates Roles/ClusterRoles bound to that user/groups. EKS **access policies** (e.g. `AmazonEKSClusterAdminPolicy`) are an alternative AWS-managed authoriser. This project deliberately uses **none** for the CI role.

## What this project configures

| Object | Value | File |
|---|---|---|
| Access entry | principal `arn:aws:iam::<acct>:role/banking-gha-deployer`, type STANDARD, Kubernetes group `banking-cicd-deployers` | `aws/eks-access/setup-eks-access.sh` |
| Namespace | `banking-dev`, Pod Security `restricted` enforced | `aws/eks-access/namespace.yaml` |
| Role + RoleBinding | `banking-cicd-deployer`, bound to group `banking-cicd-deployers` | `aws/eks-access/cicd-deployer-rbac.yaml` |
| Viewer Role + RoleBinding | read-only + port-forward for group `banking-students` | same file |
| Legacy alternative | `mapRoles` entry for `aws-auth` | `aws/eks-access/aws-auth-configmap-snippet.yaml` |

### Deployer Role - why each rule exists

| Resources | Verbs | Needed for |
|---|---|---|
| deployments | full CRUD + watch | Helm upgrades, rollout status |
| replicasets | get/list/watch | rollout status |
| services, configmaps, serviceaccounts | full CRUD | chart resources |
| **secrets** | full CRUD | **Helm 3 release storage** (one Secret per revision) |
| pods | get/list/watch/create/delete | rollout checks, `helm test` Pods |
| pods/log | get | `helm test --logs`, diagnosis |
| pods/portforward | create | smoke test through port-forward |
| endpoints, endpointslices, events | read | validation and diagnosis |
| HPA, PDB, NetworkPolicy | full CRUD | optional chart resources |

Not granted: anything cluster-scoped, other namespaces, `pods/exec`, RBAC objects themselves (the CI role cannot escalate its own permissions).

## Setup (cluster administrator, once)

```bash
export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks
aws/eks-access/setup-eks-access.sh --dry-run
aws/eks-access/setup-eks-access.sh
```

If `authenticationMode` is `CONFIG_MAP`, either switch to `API_AND_CONFIG_MAP` (`aws eks update-cluster-config ... --access-config authenticationMode=API_AND_CONFIG_MAP`, which cannot be reverted) or merge the snippet into `kube-system/aws-auth` with `kubectl edit`. **Never replace the ConfigMap**: losing the node role mapping disconnects all nodes.

## Validation

```bash
kubectl auth can-i create deployments -n banking-dev --as=x --as-group=banking-cicd-deployers   # yes
kubectl auth can-i list secrets       -n banking-dev --as=x --as-group=banking-cicd-deployers   # yes
kubectl auth can-i create deployments -n default     --as=x --as-group=banking-cicd-deployers   # no
kubectl auth can-i create clusterroles               --as=x --as-group=banking-cicd-deployers   # no
aws eks list-associated-access-policies --cluster-name $EKS_CLUSTER_NAME \
  --principal-arn arn:aws:iam::<acct>:role/banking-gha-deployer                                # empty
```

The workflow repeats the namespace checks at every run (step "16 EKS authentication").

## Temporary kubeconfig in the workflow

`aws eks update-kubeconfig --kubeconfig $RUNNER_TEMP/kubeconfig` (umask 077) writes a kubeconfig whose user is an **exec plugin** (`aws eks get-token --cluster-name ...` using the OIDC session credentials in the job environment). It contains the cluster endpoint and CA only, no secret. Tokens live about 15 minutes and are minted on demand. The file is deleted by the job's cleanup step.

## Failures

Unauthorized is scenario 12. Forbidden is scenario 13. `kubectl port-forward` forbidden means `pods/portforward` is missing (scenario 20).

## Production best practices

Use one deploy principal per environment, with namespaces per team/app. Prefer GitOps pull-based deployment (Argo CD/Flux) for production clusters so CI never holds cluster credentials. Enable EKS control-plane audit logs. Make the cluster endpoint private, with self-hosted runners inside the VPC.
