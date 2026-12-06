# LAB-40 - Deployment failure simulation and automatic rollback

**Hour 07 - End-to-end automation** | Mode: **LIVE** | Time: ~12 min

## Objective

Watch the workflow detect a bad release and roll back automatically.

## Steps

1. Note the current revision.

   ```bash
   helm -n banking-dev history customer-api --max 3
   ```

2. Run with failure_simulation=empty-dataset (smoke test fails), then with bad-readiness-probe (rollout times out after 3 min).

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-customer-api -f failure_simulation=empty-dataset
   ```

3. Read step "20 Rollback on failure", the job summary and the Helm history.

   ```bash
   helm -n banking-dev history customer-api --max 5
   ```


## Expected result

Run FAILED; history shows the failed revision followed by "Rollback to N"; the service keeps working.

## Validation

```bash
bash banking-customer-api/scripts/smoke-test.sh --app customer-api   # passes again
```

## If something goes wrong

See scenario 21 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-39](LAB-39.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-41 ->](LAB-41.md)
