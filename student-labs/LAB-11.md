# LAB-11 - Workflow inputs and controls

**Hour 02 - Continuous Integration** | Mode: **LIVE** | Time: ~10 min

## Objective

Use workflow_dispatch inputs and see timeouts, concurrency and permissions in action.

## Steps

1. Review on:, permissions:, concurrency: and defaults: in the workflow.

   ```bash
   sed -n "/^on:/,/^jobs:/p" banking-customer-api/.github/workflows/ci-cd.yml
   ```

2. Start two manual runs on main quickly: the second waits (same concurrency group).

   ```bash
   gh workflow run ci-cd.yml -f deploy=false; gh workflow run ci-cd.yml -f deploy=false
   ```

3. Run with trivy_fail_severity=HIGH,CRITICAL and compare the Trivy gate outcome.

   ```bash
   gh workflow run ci-cd.yml -f deploy=false -f trivy_fail_severity=HIGH,CRITICAL
   ```


## Expected result

Second run shows "Waiting for pending runs"; the inputs form lists five inputs.

## Validation

```bash
gh run list --workflow ci-cd.yml --limit 3
```

---
[<- LAB-10](LAB-10.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-12 ->](LAB-12.md)
