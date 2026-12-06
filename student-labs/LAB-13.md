# LAB-13 - SonarQube project and token

**Hour 03 - DevSecOps** | Mode: **LIVE** | Time: ~8 min

## Objective

Prepare SonarQube for the workflow (no webhook needed: the quality gate action polls).

## Steps

1. Create (or let the first analysis create) project key banking-customer-api.
2. Create an analysis token and store it as SONAR_TOKEN (Lab 04).
3. Check the server health from your machine / the runner.

   ```bash
   curl -s $SONAR_HOST_URL/api/system/status
   ```


## Expected result

Status UP; secret SONAR_TOKEN present.

## Validation

```bash
curl -s $SONAR_HOST_URL/api/system/status | grep -q '"UP"' && echo ok
```

## If something goes wrong

See scenario 5 in [18-TROUBLESHOOTING-GUIDE.md](../documentation/18-TROUBLESHOOTING-GUIDE.md).

---
[<- LAB-12](LAB-12.md) | [Lab manual](../documentation/20-STUDENT-LAB-MANUAL.md) | [LAB-14 ->](LAB-14.md)
