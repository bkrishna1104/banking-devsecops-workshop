# LAB-20 - Run the container securely

**Hour 04 - Docker and ECR** | Mode: **LIVE** | Time: ~8 min

## Objective

Run as non-root with a read-only filesystem, like Kubernetes will.

## Steps

1. Run with production-like restrictions.

   ```bash
   docker run --rm -d --name cust -p 8081:8081 --read-only --tmpfs /tmp \
     --cap-drop ALL --security-opt no-new-privileges -e BANKING_DATA_CUSTOMERS=200 customer-api:lab19
   ```

2. Check user, labels and readiness.

   ```bash
   docker exec cust id
   docker inspect cust --format "{{json .Config.Labels}}" | jq
   curl -s localhost:8081/actuator/health/readiness
   ```

3. Stop it.

   ```bash
   docker stop cust
   ```


## Expected result

uid=10001(banking); OCI labels show version and revision; readiness UP.

## Validation

```bash
docker exec cust touch /app/x   # must fail: Read-only file system
```

## If something goes wrong

See scenario 15 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-19](LAB-19.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-21 ->](LAB-21.md)
