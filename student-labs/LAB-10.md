# LAB-10 - Publishing test reports and coverage

**Hour 02 - Continuous Integration** | Mode: **LIVE** | Time: ~8 min

## Objective

Use the JUnit check run, annotations and the archived JaCoCo report.

## Steps

1. Open the check run "customer-api unit tests" (Checks tab / run page).
2. Download the artifact coverage-customer-api and open index.html.

   ```bash
   gh run download --repo <org>/banking-customer-api -n coverage-customer-api -D /tmp/coverage
   ```

3. Locally view the same reports.

   ```bash
   mvn -B test && ls target/surefire-reports target/site/jacoco
   ```


## Expected result

Test counts in the check run; per-package coverage in the JaCoCo HTML.

## Validation

```bash
ls /tmp/coverage/index.html
```

## If something goes wrong

See scenario 4 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-09](LAB-09.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-11 ->](LAB-11.md)
