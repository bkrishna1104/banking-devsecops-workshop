# LAB-27 - Helm chart walkthrough: lint and template

**Hour 05 - Continuous Deployment** | Mode: **LIVE** | Time: ~10 min

## Objective

Read the chart and render it before touching the cluster.

## Steps

1. Lint with the DEV values.

   ```bash
   cd banking-customer-api
   helm lint helm/customer-api -f helm/customer-api/values-dev.yaml --set image.repository=x --set image.tag=1.0.0-1-abcdef0
   ```

2. Render and inspect the manifests.

   ```bash
   helm template customer-api helm/customer-api -n banking-dev -f helm/customer-api/values-dev.yaml \
     --set image.repository=x --set image.tag=1.0.0-1-abcdef0 | less
   ```

3. Render the optional HPA/PDB/NetworkPolicy.

   ```bash
   helm template ... --set autoscaling.enabled=true --set podDisruptionBudget.enabled=true --set networkPolicy.enabled=true | grep "^kind:"
   ```


## Expected result

Deployment, Service (ClusterIP), ConfigMap, ServiceAccount, test Pod; plus HPA/PDB/NetworkPolicy when enabled.

## Validation

```bash
helm lint ... ; echo "exit=$?"   # 0
```

## If something goes wrong

See scenario 18 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-26](LAB-26.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-28 ->](LAB-28.md)
