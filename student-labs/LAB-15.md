# LAB-15 - Quality gate (LIVE failure demo)

**Hour 03 - DevSecOps** | Mode: **LIVE** | Time: ~10 min

## Objective

See a failing quality gate stop the workflow before any image is built.

## Steps

1. Instructor: create a strict gate (e.g. Coverage on overall code < 95% = fail) and assign it to banking-customer-api.
2. Run the workflow.

   ```bash
   gh workflow run ci-cd.yml -f deploy=false
   ```

3. Restore the default "Sonar way" gate and re-run the failed job ("Re-run failed jobs").

## Expected result

Step "07 Quality gate" fails; Docker steps never run; after restoring the gate the run passes.

## Validation

```bash
# Run page: steps after "07 Quality gate" are skipped
```

## If something goes wrong

See scenario 6 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-14](LAB-14.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-16 ->](LAB-16.md)
