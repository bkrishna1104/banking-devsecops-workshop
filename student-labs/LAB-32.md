# LAB-32 - Pipeline standardisation across four workflows

**Hour 06 - Multi-service pipelines** | Mode: **LIVE** | Time: ~8 min

## Objective

See how four standalone workflows stay consistent, and what the trade-off is.

## Steps

1. Compare two Java workflows: only names and the port differ.

   ```bash
   diff banking-customer-api/.github/workflows/ci-cd.yml banking-account-api/.github/workflows/ci-cd.yml
   ```

2. Compare the Java and Node.js variants.

   ```bash
   diff banking-customer-api/.github/workflows/ci-cd.yml banking-frontend/.github/workflows/ci-cd.yml | less
   ```

3. Run the drift guard and actionlint.

   ```bash
   python3 validation/check_workflow_drift.py .
   (cd banking-frontend && actionlint)
   ```

4. Read 14-PIPELINE-STANDARDISATION.md ("When to move to reusable workflows").

## Expected result

You can name the variation points (env block, toolchain, build/test/Sonar steps).

## Validation

```bash
python3 validation/check_workflow_drift.py . ; echo "exit=$?"   # 0
```

---
[<- LAB-31](LAB-31.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-33 ->](LAB-33.md)
