# LAB-26 - EKS authentication and temporary kubeconfig

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~8 min

## Objective

Build a per-build kubeconfig that contains no secret.

## Steps

1. Generate a temporary kubeconfig.

   ```bash
   export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks   # use the values from your instructor
   export KUBECONFIG=$(mktemp)
   aws eks update-kubeconfig --name $EKS_CLUSTER_NAME --kubeconfig $KUBECONFIG --alias banking-dev
   ```

2. Look at the user section: an exec plugin, no token.

   ```bash
   kubectl config view --minify -o jsonpath="{.users[0].user.exec}" | jq
   ```

3. Run the same RBAC checks as the pipeline.

   ```bash
   kubectl auth can-i create deployments -n banking-dev
   ```


## Expected result

exec.command is "aws" with args eks get-token; no static token is stored.

## Validation

```bash
rm -f "$KUBECONFIG"
```

## If something goes wrong

See scenario 12 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-25](LAB-25.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-27 ->](LAB-27.md)
