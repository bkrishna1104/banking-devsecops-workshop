# LAB-08 - Build step and dependency caching

**Hour 02 - Continuous Integration** | Mode: **LIVE** | Time: ~6 min

## Objective

Understand compilation/packaging, setup-java caching and why tests are a separate step.

## Steps

1. Read the toolchain and build steps.

   ```bash
   grep -n -A8 "02 Set up Java 21\|03 Build" banking-customer-api/.github/workflows/ci-cd.yml
   ```

2. Compare the duration of "02 Set up Java 21" and "03 Build" between the first and second run (Maven cache hit).
3. Reproduce locally.

   ```bash
   cd banking-customer-api && mvn -B -ntp -DskipTests clean package && ls -lh target/*.jar
   ```


## Expected result

Second run restores ~/.m2 from cache and builds faster.

## Validation

```bash
java -Djarmode=tools -jar target/banking-customer-api.jar list-layers
```

## If something goes wrong

See scenario 3 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-07](LAB-07.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-09 ->](LAB-09.md)
