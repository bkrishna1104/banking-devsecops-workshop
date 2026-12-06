# LAB-03 - GitHub repository setup

**Hour 01 - Project setup** | Mode: **LIVE** | Time: ~8 min

## Objective

Publish the four independent repositories whose workflows GitHub Actions will run.

## Steps

1. Create four empty repositories in your GitHub organisation (no README).

   ```bash
   # banking-customer-api banking-account-api banking-transaction-api banking-frontend
   ```

2. Push each folder as its own repository (workflows are NOT yet configured, the first runs will fail on missing settings - that is expected).

   ```bash
   for r in banking-customer-api banking-account-api banking-transaction-api banking-frontend; do
     (cd $r && git init -b main && git add . && git commit -m "Initial import" && \
      git remote add origin https://github.com/<org>/$r.git && git push -u origin main)
   done
   ```

3. Confirm every repository carries its own workflows.

   ```bash
   ls banking-*/.github/workflows/
   ```


## Expected result

Four repositories, each with ci-cd.yml and rollback.yml under .github/workflows.

## Validation

```bash
gh workflow list --repo <org>/banking-customer-api
```

## If something goes wrong

See scenario 2 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-02](LAB-02.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-04 ->](LAB-04.md)
