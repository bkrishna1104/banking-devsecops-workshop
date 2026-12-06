# LAB-41 - Manual rollback workflow and final demonstration

**Hour 07 - End-to-end automation** | Mode: **LIVE** | Time: ~10 min

## Objective

Perform a controlled rollback with the rollback workflow, present the system, and clean up.

## Steps

1. Run the rollback workflow (empty revision = previous).

   ```bash
   gh workflow run rollback.yml --repo <org>/banking-frontend -f reason="Lab 41 rollback drill"
   gh run watch --repo <org>/banking-frontend
   ```

2. Verify revision, running image and smoke test (shown in the job summary).

   ```bash
   helm -n banking-dev history frontend --max 3
   ```

3. Final demo: PR -> gates -> merge -> OIDC -> ECR -> EKS -> smoke test -> portal.
4. Clean up project resources only (instructor decides the flags).

   ```bash
   scripts/cleanup.sh            # releases only
   # scripts/cleanup.sh --delete-namespace --delete-ecr   # end of course
   ```


## Expected result

Rollback creates a new Helm revision equal to the chosen one; cleanup removes only banking resources.

## Validation

```bash
helm -n banking-dev list   # empty after cleanup
```

## If something goes wrong

See scenario 21 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-40](LAB-40.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | 
