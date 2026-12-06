# LAB-05 - AWS trust: GitHub OIDC instead of access keys

**Hour 01 - Project setup** | Mode: **LIVE** | Time: ~8 min

## Objective

Understand how a workflow obtains a 1-hour AWS session without any stored key.

## Steps

1. Read the trust policy: issuer, audience and the exact subjects allowed.

   ```bash
   cat aws/iam/banking-gha-deployer-trust-policy.json
   ```

2. Run the pre-flight check from your workstation (or cloud shell).

   ```bash
   export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks   # use the values from your instructor
   scripts/preflight-check.sh
   ```

3. Instructor: show the OIDC provider and role.

   ```bash
   aws iam list-open-id-connect-providers
   aws iam get-role --role-name banking-gha-deployer --query Role.AssumeRolePolicyDocument
   ```


## Expected result

You can explain why a pull request, a feature branch or another repository cannot assume banking-gha-deployer.

## Validation

```bash
scripts/preflight-check.sh; echo "exit=$?"
```

## If something goes wrong

See scenario 10 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-04](LAB-04.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-06 ->](LAB-06.md)
