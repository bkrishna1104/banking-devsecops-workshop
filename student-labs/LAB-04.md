# LAB-04 - Secrets, variables and the dev environment

**Hour 01 - Project setup** | Mode: **LIVE** | Time: ~10 min

## Objective

Store every secret in GitHub (never in code) and create the protected "dev" environment.

## Steps

1. Variables (org or repo level): region, cluster, SonarQube URL.

   ```bash
   gh variable set BANKING_AWS_REGION  --repo <org>/banking-customer-api --body ap-south-1
   gh variable set BANKING_EKS_CLUSTER --repo <org>/banking-customer-api --body banking-training-eks
   gh variable set SONAR_HOST_URL      --repo <org>/banking-customer-api --body https://<sonarqube>
   ```

2. Repository secret SONAR_TOKEN.

   ```bash
   gh secret set SONAR_TOKEN --repo <org>/banking-customer-api
   ```

3. Settings > Environments > New environment "dev": deployment branches = main; add environment secret AWS_DEPLOY_ROLE_ARN.

   ```bash
   gh secret set AWS_DEPLOY_ROLE_ARN --env dev --repo <org>/banking-customer-api
   ```


## Expected result

Settings show 3 variables, 1 repository secret and environment "dev" with 1 secret; values are never displayed again.

## Validation

```bash
gh secret list --repo <org>/banking-customer-api; gh secret list --env dev --repo <org>/banking-customer-api
```

## If something goes wrong

See scenario 5 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-03](LAB-03.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-05 ->](LAB-05.md)
