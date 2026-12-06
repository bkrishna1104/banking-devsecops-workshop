# LAB-38 - Source code change to automated deployment

**Hour 07 - End-to-end automation** | Mode: **LIVE** | Time: ~10 min

## Objective

Make a visible change and watch it flow to banking-dev without manual steps.

## Steps

1. Change the training banner text in the frontend on a branch and open a PR.

   ```bash
   cd banking-frontend && git checkout -b lab38-banner
   sed -i "s/Training environment/TechVantage training environment/" src/App.jsx
   npm test && git commit -am "Lab 38: banner text" && git push -u origin lab38-banner && gh pr create --fill
   ```

2. Wait for the PR checks, merge the PR, and watch the push-triggered run deploy.

   ```bash
   gh pr merge --squash --delete-branch && gh run watch
   ```

3. Reload the portal after the deployment.

## Expected result

PR run: build-and-scan only; merge run: deploy to dev; banner updated.

## Validation

```bash
kubectl -n banking-dev get deploy frontend -o jsonpath="{.metadata.labels.app\.kubernetes\.io/version}"
```

## If something goes wrong

See scenario 22 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-37](LAB-37.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-39 ->](LAB-39.md)
