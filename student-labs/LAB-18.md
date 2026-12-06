# LAB-18 - Security gate validation

**Hour 03 - DevSecOps** | Mode: **LIVE** | Time: ~8 min

## Objective

Prove that a failed build, quality or security gate prevents deployment.

## Steps

1. Compare the run graphs of the Lab 09, 15 and 16 runs.
2. Confirm no new image tag was pushed for those runs.

   ```bash
   aws ecr describe-images --repository-name banking/customer-api --query "imageDetails[].imageTags[]" --output text
   ```

3. Read diagram 11 (DevSecOps security gates).

   ```bash
   less architecture/11-devsecops-security-gates.mmd
   ```


## Expected result

Only successful runs on main have images in ECR.

## Validation

```bash
# ECR tags contain only run numbers of green deploy runs
```

---
[<- LAB-17](LAB-17.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-19 ->](LAB-19.md)
