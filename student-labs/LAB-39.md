# LAB-39 - End-to-end application validation

**Hour 07 - End-to-end automation** | Mode: **LIVE** | Time: ~8 min

## Objective

Validate the whole system with the project scripts.

## Steps

1. Run deployment validation (Helm, rollout, endpoints, images, DNS).

   ```bash
   scripts/validate-deployment.sh
   ```

2. Run all smoke tests.

   ```bash
   scripts/smoke-test.sh
   ```

3. Walk the UI: search "Sharma", open a profile, account enquiry, transfer > 2,00,000 (PENDING).

## Expected result

"DEPLOYMENT VALID" and "ALL COMPONENTS PASSED THE SMOKE TEST".

## Validation

```bash
scripts/validate-deployment.sh; echo "exit=$?"
```

## If something goes wrong

See scenario 17 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-38](LAB-38.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-40 ->](LAB-40.md)
