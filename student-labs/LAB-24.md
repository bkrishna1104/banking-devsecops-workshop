# LAB-24 - Push to ECR and prove tag immutability

**Hour 04 - Docker and ECR** | Mode: **LIVE** | Time: ~8 min

## Objective

Publish an image and see ECR refuse to overwrite a tag.

## Steps

1. Run the customer-api workflow with deploy=true (or push manually with a unique student tag).
2. Try to push a DIFFERENT image with the SAME tag (instructor demo).

   ```bash
   docker tag busybox:latest $ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com/banking/customer-api:<existing-tag>
   docker push $ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com/banking/customer-api:<existing-tag>
   ```

3. List images and scan findings.

   ```bash
   aws ecr describe-images --repository-name banking/customer-api --query "imageDetails[].[imageTags[0],imageDigest,imagePushedAt]" --output table
   ```


## Expected result

Second push fails with "...cannot be overwritten because the repository is immutable".

## Validation

```bash
aws ecr describe-image-scan-findings --repository-name banking/customer-api --image-id imageTag=<tag> --query imageScanFindings.findingSeverityCounts
```

## If something goes wrong

See scenario 11 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-23](LAB-23.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-25 ->](LAB-25.md)
