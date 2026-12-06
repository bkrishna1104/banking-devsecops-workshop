# LAB-25 - Namespace, Pod Security and RBAC review

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~8 min

## Objective

Understand the boundaries the workflow deploys into.

## Steps

1. Inspect namespace labels.

   ```bash
   kubectl get ns banking-dev --show-labels
   ```

2. Read the Role and list what the deployer may do.

   ```bash
   kubectl -n banking-dev describe role banking-cicd-deployer
   ```

3. Try a Pod that ignores the security baseline and see Pod Security reject it.

   ```bash
   kubectl -n banking-dev run bad --image=busybox --restart=Never -- sleep 1   # runs as root, no securityContext
   ```


## Expected result

pod-security.kubernetes.io/enforce=restricted; the Pod is rejected.

## Validation

```bash
kubectl -n banking-dev get pods bad 2>&1 | grep -q NotFound && echo "rejected as expected"
```

## If something goes wrong

See scenario 13 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-24](LAB-24.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-26 ->](LAB-26.md)
