# LAB-21 - Image versioning and tagging strategy

**Hour 04 - Docker and ECR** | Mode: **LIVE** | Time: ~6 min

## Objective

Apply the immutable tag convention.

## Steps

1. Tag the local image as the pipeline would.

   ```bash
   TAG=1.0.0-0-$(git rev-parse --short=7 HEAD)
   docker tag customer-api:lab19 customer-api:$TAG
   docker tag customer-api:lab19 customer-api:git-$(git rev-parse HEAD)
   ```

2. Read the "Tagging strategy" section in 10-ECR-SETUP.md.

## Expected result

Two local tags pointing to the same image ID.

## Validation

```bash
docker images customer-api --format "{{.Tag}} {{.ID}}"
```

---
[<- LAB-20](LAB-20.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-22 ->](LAB-22.md)
