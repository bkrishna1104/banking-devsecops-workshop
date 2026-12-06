# LAB-06 - ECR and EKS access validation

**Hour 01 - Project setup** | Mode: **LIVE** | Time: ~8 min

## Objective

Confirm repositories exist with immutable tags and that the deployer identity is confined to banking-dev.

## Steps

1. Validate the ECR repositories.

   ```bash
   export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks   # use the values from your instructor
   scripts/create-ecr-repositories.sh --validate-only
   ```

2. Check Kubernetes RBAC for the deployer group (instructor/admin kubeconfig).

   ```bash
   kubectl auth can-i create deployments -n banking-dev --as=x --as-group=banking-cicd-deployers
   kubectl auth can-i create deployments -n default    --as=x --as-group=banking-cicd-deployers
   ```

3. Run the full environment validation.

   ```bash
   scripts/validate-environment.sh
   ```


## Expected result

Four repositories IMMUTABLE + scanOnPush; RBAC answers yes for banking-dev and no for default.

## Validation

```bash
scripts/validate-environment.sh   # "environment OK"
```

## If something goes wrong

See scenario 13 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-05](LAB-05.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-07 ->](LAB-07.md)
