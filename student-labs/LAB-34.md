# LAB-34 - Onboard the Transaction API

**Hour 06 - Multi-service pipelines** | Mode: **LIVE** | Time: ~8 min

## Objective

Repeat onboarding and exercise the simulated transfer.

## Steps

1. Configure the repository (Lab 04) and run the workflow with deploy=true.

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-transaction-api -f deploy=true
   ```

2. Simulate a transfer.

   ```bash
   kubectl -n banking-dev port-forward svc/transaction-api 8083:8083 &
   curl -s -X POST localhost:8083/api/v1/transfers -H "Content-Type: application/json" \
     -d '{"fromAccountId":"ACC000000001","toAccountId":"ACC000000002","amount":250}' | jq
   ```


## Expected result

Response has status SUCCESS/FAILED/PENDING and "simulated": true.

## Validation

```bash
bash banking-transaction-api/scripts/smoke-test.sh --app transaction-api
```

## If something goes wrong

See scenario 17 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-33](LAB-33.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-35 ->](LAB-35.md)
