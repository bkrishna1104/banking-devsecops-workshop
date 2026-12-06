# LAB-07 - First workflow run (CI only)

**Hour 02 - Continuous Integration** | Mode: **LIVE** | Time: ~10 min

## Objective

Run the Customer API workflow manually without deployment and read the run.

## Steps

1. Actions tab > "customer-api CI/CD" > Run workflow: untick "deploy".

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-customer-api -f deploy=false
   gh run watch --repo <org>/banking-customer-api
   ```

2. Open the run: graph of jobs build-and-scan -> deploy (skipped) -> notify.
3. Find the image tag in the job summary.

   ```bash
   # Summary: "customer-api `1.0.0-<run>-<sha>`"
   ```


## Expected result

build-and-scan and notify green; deploy shown as skipped.

## Validation

```bash
gh run list --repo <org>/banking-customer-api --workflow ci-cd.yml --limit 1
```

## If something goes wrong

See scenario 2 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-06](LAB-06.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-08 ->](LAB-08.md)
