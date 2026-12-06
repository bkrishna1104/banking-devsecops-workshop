# LAB-30 - Smoke testing through port-forward

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~6 min

## Objective

Verify real functionality without exposing the service.

## Steps

1. Run the smoke test script used by the workflow.

   ```bash
   bash banking-customer-api/scripts/smoke-test.sh --app customer-api --namespace banking-dev
   ```

2. Manually port-forward and browse Swagger.

   ```bash
   kubectl -n banking-dev port-forward svc/customer-api 8081:8081
   # http://localhost:8081/swagger-ui.html
   ```


## Expected result

All smoke checks PASS.

## Validation

```bash
echo "exit=$?"   # 0
```

## If something goes wrong

See scenario 20 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-29](LAB-29.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-31 ->](LAB-31.md)
