# LAB-01 - Business requirements and architecture walkthrough

**Hour 01 - Project setup** | Mode: **LIVE** | Time: ~8 min

## Objective

Understand what the Internal Banking Operations Portal does, who uses it and how the four components fit together.

## Steps

1. Read the business context and the training compromises.

   ```bash
   less documentation/02-BUSINESS-REQUIREMENTS.md
   ```

2. Open the architecture diagrams (GitHub renders Mermaid).

   ```bash
   less architecture/README.md   # diagrams 1, 2, 3
   ```

3. Identify the Kubernetes Service name and port of each component.

   ```bash
   grep -h "port:" banking-*/helm/*/values.yaml | sort -u
   ```


## Expected result

You can explain: frontend (NGINX :8080) -> customer-api :8081, account-api :8082 -> customer-api, transaction-api :8083 -> account-api.

## Validation

```bash
Answer the 3 checkpoint questions at the end of 05-APPLICATION-ARCHITECTURE.md.
```

---
 | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-02 ->](LAB-02.md)
