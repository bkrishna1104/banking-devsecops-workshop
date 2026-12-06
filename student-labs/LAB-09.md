# LAB-09 - Unit tests and a failing pull request

**Hour 02 - Continuous Integration** | Mode: **LIVE** | Time: ~8 min

## Objective

See test failures block a pull request while reports are still published.

## Steps

1. Read how failures are captured (continue-on-error) and enforced later.

   ```bash
   grep -n -B1 -A4 "04 Unit tests\|05 Enforce" banking-customer-api/.github/workflows/ci-cd.yml
   ```

2. Break a test on a branch and open a pull request.

   ```bash
   git checkout -b lab09-broken-test
   sed -i 's/value("CUST000001")/value("CUST999999")/' src/test/java/com/techvantage/banking/customer/web/CustomerApiIntegrationTest.java
   git commit -am "Lab 09: break a test" && git push -u origin lab09-broken-test
   gh pr create --fill
   ```

3. Inspect the PR checks: failing check run with the test annotation.

## Expected result

PR shows a red "customer-api unit tests" check; "05 Enforce unit test result" fails; nothing is deployed.

## Validation

```bash
# Then close the PR: gh pr close --delete-branch
```

## If something goes wrong

See scenario 4 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-08](LAB-08.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-10 ->](LAB-10.md)
