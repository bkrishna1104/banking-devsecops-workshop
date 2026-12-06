# LAB-23 - ECR authentication

**Hour 04 - Docker and ECR** | Mode: **LIVE** | Time: ~6 min

## Objective

Log in to ECR with a short-lived token stored in an isolated Docker config.

## Steps

1. Log in like the pipeline does.

   ```bash
   export AWS_REGION=ap-south-1 EKS_CLUSTER_NAME=banking-training-eks   # use the values from your instructor
   export DOCKER_CONFIG=$(mktemp -d)
   ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
   aws ecr get-login-password | docker login --username AWS --password-stdin $ACCOUNT.dkr.ecr.$AWS_REGION.amazonaws.com
   ```

2. Inspect where the token went.

   ```bash
   ls -l $DOCKER_CONFIG; cat $DOCKER_CONFIG/config.json | jq "keys"
   ```


## Expected result

"Login Succeeded"; credentials exist only in the temporary DOCKER_CONFIG directory.

## Validation

```bash
rm -rf "$DOCKER_CONFIG"   # what the cleanup stage does
```

## If something goes wrong

See scenario 10 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-22](LAB-22.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-24 ->](LAB-24.md)
