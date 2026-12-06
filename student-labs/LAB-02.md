# LAB-02 - Source code walkthrough and local Customer API run

**Hour 01 - Project setup** | Mode: **LIVE** | Time: ~10 min

## Objective

Build, test and run one microservice locally to understand the code before automating it.

## Steps

1. Run the unit tests (H2 + synthetic data, no external services).

   ```bash
   cd banking-customer-api && mvn -B -ntp test
   ```

2. Start the service with a small dataset.

   ```bash
   BANKING_DATA_CUSTOMERS=100 mvn -B -ntp spring-boot:run
   ```

3. In a second terminal call the API.

   ```bash
   curl -s localhost:8081/api/v1/customers/CUST000001 | jq
   curl -s localhost:8081/actuator/health/readiness
   open http://localhost:8081/swagger-ui.html
   ```


## Expected result

Tests pass; the API returns a fictional customer with an example.com e-mail.

## Validation

```bash
curl -s localhost:8081/api/v1/info | jq .dataset   # {"customers":100,"kycRecords":100}
```

## If something goes wrong

See scenario 3 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-01](LAB-01.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-03 ->](LAB-03.md)
