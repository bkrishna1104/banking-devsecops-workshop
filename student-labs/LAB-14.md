# LAB-14 - SonarQube analysis step

**Hour 03 - DevSecOps** | Mode: **LIVE** | Time: ~8 min

## Objective

Run static analysis with coverage import.

## Steps

1. Re-run the workflow with deploy=false.

   ```bash
   gh workflow run ci-cd.yml -f deploy=false
   ```

2. Open the SonarQube dashboard link printed by step "06 SonarQube analysis".
3. Note: coverage comes from target/site/jacoco/jacoco.xml (pom.xml property).

   ```bash
   grep -n "sonar.coverage" banking-customer-api/pom.xml
   ```


## Expected result

Project dashboard with bugs, vulnerabilities, code smells, coverage and duplications.

## Validation

```bash
# Step log: "ANALYSIS SUCCESSFUL, you can find the results at ..."
```

## If something goes wrong

See scenario 5 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-13](LAB-13.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-15 ->](LAB-15.md)
