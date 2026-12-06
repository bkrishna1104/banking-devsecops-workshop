# LAB-33 - Onboard the Account API

**Hour 06 - Multi-service pipelines** | Mode: **LIVE** | Time: ~10 min

## Objective

Deploy a second microservice with its own workflow and verify Kubernetes DNS.

## Steps

1. Configure variables, SONAR_TOKEN and environment dev (Lab 04) for banking-account-api, then run the workflow with deploy=true.

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-account-api -f deploy=true
   ```

2. Verify account-api -> customer-api DNS from inside the Pod.

   ```bash
   kubectl -n banking-dev exec deploy/account-api -- nslookup customer-api
   kubectl -n banking-dev exec deploy/account-api -- wget -qO- http://customer-api:8081/actuator/health/readiness
   ```

3. Call the enriched endpoint.

   ```bash
   kubectl -n banking-dev port-forward svc/account-api 8082:8082 &
   curl -s localhost:8082/api/v1/accounts/by-customer/CUST000001 | jq "{customerLookup, accountCount, customer}"
   ```


## Expected result

customerLookup = OK with the customer name from customer-api.

## Validation

```bash
bash banking-account-api/scripts/smoke-test.sh --app account-api
```

## If something goes wrong

See scenario 17 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-32](LAB-32.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-34 ->](LAB-34.md)
