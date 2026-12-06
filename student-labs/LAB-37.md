# LAB-37 - Branch protection and required checks

**Hour 07 - End-to-end automation** | Mode: **LIVE** | Time: ~8 min

## Objective

Make the security gates mandatory for every change to main.

## Steps

1. Settings > Branches (or Rules > Rulesets) > protect main: require a pull request and the status check "Build, test and security gates".
2. Confirm the dev environment only accepts deployments from main.

   ```bash
   # Settings > Environments > dev > Deployment branches: main
   ```

3. Try to push directly to main and observe the rejection.

   ```bash
   git commit --allow-empty -m "direct push test" && git push origin main
   ```


## Expected result

Direct push rejected; changes must go through a PR whose gates are green.

## Validation

```bash
gh api repos/<org>/banking-frontend/branches/main/protection --jq .required_status_checks.contexts
```

## If something goes wrong

See scenario 22 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-36](LAB-36.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-38 ->](LAB-38.md)
