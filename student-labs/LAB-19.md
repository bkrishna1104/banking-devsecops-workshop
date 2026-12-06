# LAB-19 - Multi-stage Dockerfile walkthrough and local build

**Hour 04 - Docker and ECR** | Mode: **LIVE** | Time: ~10 min

## Objective

Understand each Dockerfile instruction and build the image locally.

## Steps

1. Read the annotated Dockerfile and 12-DOCKERFILE-EXPLAINED.md.

   ```bash
   less banking-customer-api/Dockerfile
   ```

2. Build with BuildKit.

   ```bash
   cd banking-customer-api && DOCKER_BUILDKIT=1 docker build -t customer-api:lab19 \
     --build-arg APP_VERSION=1.0.0 --build-arg GIT_COMMIT=$(git rev-parse HEAD) .
   ```

3. Compare image sizes of build and runtime stages.

   ```bash
   docker images customer-api:lab19
   ```


## Expected result

Runtime image is a JRE-only alpine image (roughly 250 MB), much smaller than the Maven build stage.

## Validation

```bash
docker image inspect customer-api:lab19 --format "{{.Config.User}} {{.Size}}"   # 10001:10001
```

## If something goes wrong

See scenario 9 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-18](LAB-18.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-20 ->](LAB-20.md)
