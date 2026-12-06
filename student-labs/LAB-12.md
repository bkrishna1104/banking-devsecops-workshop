# LAB-12 - Build identity: commit SHA, run number, immutable tag

**Hour 02 - Continuous Integration** | Mode: **LIVE** | Time: ~8 min

## Objective

Trace any running container back to its commit and workflow run.

## Steps

1. Find where IMAGE_TAG is computed.

   ```bash
   grep -n "TAG=" banking-customer-api/.github/workflows/ci-cd.yml | head
   ```

2. Verify the regex guard used in the workflow.

   ```bash
   tag=1.0.0-12-a1b2c3d; [[ $tag =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?-[0-9]+-[0-9a-f]{7}$ ]] && echo valid
   ```

3. Explain why "latest" is never used (10-ECR-SETUP.md, "Tagging strategy").

## Expected result

You can map 1.0.0-12-a1b2c3d to version 1.0.0, workflow run 12, commit a1b2c3d.

## Validation

```bash
echo valid
```

---
[<- LAB-11](LAB-11.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-13 ->](LAB-13.md)
