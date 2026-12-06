# LAB-28 - Deploy the Customer API with the workflow

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~8 min

## Objective

Run the full workflow into banking-dev through the protected environment.

## Steps

1. Run workflow with deploy=true (or push a commit to main).

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-customer-api -f deploy=true
   ```

2. If the instructor enabled required reviewers on "dev", approve the deployment.
3. Watch the deployment from your terminal and check the Helm release.

   ```bash
   kubectl -n banking-dev get pods -w
   helm -n banking-dev history customer-api
   ```


## Expected result

Job "Publish and deploy to DEV" green; repository Environments panel shows an active dev deployment; Pod 1/1 Running.

## Validation

```bash
kubectl -n banking-dev get deploy customer-api -o jsonpath="{.spec.template.spec.containers[0].image}"
```

## If something goes wrong

See scenario 18 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-27](LAB-27.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-29 ->](LAB-29.md)
