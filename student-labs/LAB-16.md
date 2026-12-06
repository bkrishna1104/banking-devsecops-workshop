# LAB-16 - Gitleaks secret scanning (LIVE failure demo)

**Hour 03 - DevSecOps** | Mode: **LIVE** | Time: ~8 min

## Objective

Catch a committed credential in a pull request and learn the correct response.

## Steps

1. On a throw-away branch commit a FICTITIOUS payment-gateway API key and open a PR.

   ```bash
   git checkout -b lab16-leak
   echo 'payment_gateway_api_key = "tvs8f3K2pQ9xLm4Rz7vN1bW6cYh0dTj5sAeU"' > leaked.properties
   git add leaked.properties && git commit -m "Lab 16 leak" && git push -u origin lab16-leak && gh pr create --fill
   ```

2. Download the artifact security-reports-customer-api and read gitleaks-report.json (secret redacted).

   ```bash
   gh run download -n security-reports-customer-api -D /tmp/sec && jq ".[].RuleID" /tmp/sec/gitleaks-report.json
   ```

3. Discuss: rotate, purge history, prevent (pre-commit, GitHub push protection). Close the PR.

   ```bash
   gh pr close --delete-branch
   ```


## Expected result

Step "08 Secret scan (Gitleaks)" fails; nothing is built or pushed.

## Validation

```bash
gitleaks detect --source . --redact -v   # locally on the branch
```

## If something goes wrong

See scenario 7 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-15](LAB-15.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-17 ->](LAB-17.md)
