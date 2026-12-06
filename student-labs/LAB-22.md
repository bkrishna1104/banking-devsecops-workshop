# LAB-22 - Trivy image scanning

**Hour 04 - Docker and ECR** | Mode: **LIVE** | Time: ~8 min

## Objective

Scan OS packages and application libraries inside the image before pushing.

## Steps

1. Scan the image.

   ```bash
   trivy image --severity HIGH,CRITICAL customer-api:lab19
   ```

2. Apply the gate used by the pipeline.

   ```bash
   trivy image --severity CRITICAL --ignore-unfixed --exit-code 1 customer-api:lab19; echo "exit=$?"
   ```

3. Discuss remediation: bump RUNTIME_IMAGE build-arg vs dependency upgrade.

## Expected result

A report separated into OS (alpine) and Java (jar) sections.

## Validation

```bash
echo "exit code 0 = gate passes"
```

## If something goes wrong

See scenario 8 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-21](LAB-21.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-23 ->](LAB-23.md)
