# LAB-36 - Deploy the frontend and open the portal

**Hour 06 - Multi-service pipelines** | Mode: **LIVE** | Time: ~10 min

## Objective

Deploy the last component and use the complete application.

## Steps

1. Run the frontend workflow with deploy=true.

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-frontend -f deploy=true
   ```

2. Open the portal through port-forward (or the existing internal ingress).

   ```bash
   kubectl -n banking-dev port-forward svc/frontend 8080:8080
   # http://localhost:8080
   ```

3. Check the DEV badge, version, Service health page and a customer profile.

## Expected result

Portal shows the DEV badge, run number and all three services UP.

## Validation

```bash
bash banking-frontend/scripts/smoke-test.sh --app frontend
```

## If something goes wrong

See scenario 17 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-35](LAB-35.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-37 ->](LAB-37.md)
