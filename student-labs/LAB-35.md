# LAB-35 - The Node.js workflow variant (CI-only run)

**Hour 06 - Multi-service pipelines** | Mode: **LIVE** | Time: ~10 min

## Objective

Understand the frontend-specific steps: setup-node, npm ci, lint, Vitest + JUnit report, sonarqube-scan-action with lcov.

## Steps

1. Review the toolchain, build, test and SonarQube steps of the frontend workflow.

   ```bash
   sed -n "/02 Set up Node.js/,/07 Quality gate/p" banking-frontend/.github/workflows/ci-cd.yml
   ```

2. Review the scanner configuration.

   ```bash
   cat banking-frontend/sonar-project.properties
   ```

3. Configure the repository (Lab 04) and run with deploy=false.

   ```bash
   gh workflow run ci-cd.yml --repo <org>/banking-frontend -f deploy=false
   ```


## Expected result

build-and-scan green; check run shows 18 Vitest tests; SonarQube project banking-frontend shows coverage.

## Validation

```bash
# Check run "frontend unit tests": 18 passed
```

## If something goes wrong

See scenario 4 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-34](LAB-34.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-36 ->](LAB-36.md)
