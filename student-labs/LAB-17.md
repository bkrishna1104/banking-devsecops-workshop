# LAB-17 - Trivy filesystem and dependency scan

**Hour 03 - DevSecOps** | Mode: **LIVE** | Time: ~8 min

## Objective

Read dependency vulnerabilities and understand the severity gate.

## Steps

1. Download reports/trivy-fs-report.txt from the build artefacts.
2. Run the same scan locally.

   ```bash
   cd banking-frontend && trivy fs --scanners vuln,secret,misconfig --skip-dirs node_modules .
   ```

3. Introduce an old dependency on a branch and observe the gate (instructor demo).

   ```bash
   # e.g. pin an outdated library version in package.json, npm install, push
   ```


## Expected result

Report lists packages, installed and fixed versions; gate fails only for TRIVY_FAIL_SEVERITY with fixes available.

## Validation

```bash
trivy fs --severity CRITICAL --ignore-unfixed --exit-code 1 . ; echo "exit=$?"
```

## If something goes wrong

See scenario 8 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-16](LAB-16.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-18 ->](LAB-18.md)
