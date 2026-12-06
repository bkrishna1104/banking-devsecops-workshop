# LAB-29 - Rollout validation and probes

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~8 min

## Objective

Understand startup, readiness and liveness probes and the rollout checks.

## Steps

1. Describe the Pod probes.

   ```bash
   kubectl -n banking-dev describe pod -l app.kubernetes.io/name=customer-api | grep -E "Liveness|Readiness|Startup"
   ```

2. Run the same checks as rolloutValidate.

   ```bash
   kubectl -n banking-dev rollout status deploy/customer-api --timeout=120s
   kubectl -n banking-dev get endpoints customer-api
   ```

3. Observe readiness gating during start-up (delete the Pod and watch READY).

   ```bash
   kubectl -n banking-dev delete pod -l app.kubernetes.io/name=customer-api; kubectl -n banking-dev get pods -w
   ```


## Expected result

New Pod shows 0/1 while seeding data, then 1/1; endpoints appear only after readiness.

## Validation

```bash
kubectl -n banking-dev get endpoints customer-api -o jsonpath="{.subsets[*].addresses[*].ip}"
```

## If something goes wrong

See scenario 19 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-28](LAB-28.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-30 ->](LAB-30.md)
