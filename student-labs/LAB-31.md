# LAB-31 - Helm history and release inspection

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~6 min

## Objective

Know where Helm stores state and how to read it.

## Steps

1. List release Secrets.

   ```bash
   kubectl -n banking-dev get secrets -l owner=helm
   ```

2. Read release values and manifest.

   ```bash
   helm -n banking-dev get values customer-api
   helm -n banking-dev get manifest customer-api | head -40
   ```


## Expected result

One sh.helm.release.v1.customer-api.vN Secret per revision.

## Validation

```bash
helm -n banking-dev status customer-api
```

## If something goes wrong

See scenario 21 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-30](LAB-30.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-32 ->](LAB-32.md)
