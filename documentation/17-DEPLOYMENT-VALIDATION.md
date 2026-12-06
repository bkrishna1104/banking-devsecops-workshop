# 17 - Deployment Validation

Three layers of validation, from automatic to manual.

## 1. Inside the workflow (every deployment)

| Check | Step | Command (simplified) |
|---|---|---|
| Chart renders with real values | 17 Helm deploy | `helm lint` + `helm template` |
| Pods Ready within timeout | 17 Helm deploy | `helm upgrade --install --wait --timeout 6m` |
| Rollout complete | 18 Rollout validation | `kubectl rollout status deploy/<app> --timeout=300s` |
| Running image is the one just built | 18 Rollout validation | jsonpath `.spec.template.spec.containers[0].image` equals `ECR_IMAGE:IMAGE_TAG` |
| All replicas Ready | 18 Rollout validation | `.status.readyReplicas >= .spec.replicas` |
| Service has endpoints | 18 Rollout validation | `kubectl get endpoints <app>` non-empty |
| Functional behaviour | 19 Smoke test | `scripts/smoke-test.sh --app <app>` through port-forward |
| In-cluster connectivity (optional) | 19 Smoke test | `helm test <release> --logs` |

## 2. Project scripts (on demand)

```bash
scripts/validate-deployment.sh       # all 4 releases + service-to-service DNS from inside the Pods
scripts/smoke-test.sh                # all 4 smoke tests in dependency order
```

`validate-deployment.sh` uses `kubectl exec`, so it needs `pods/exec` (instructor/admin kubeconfig). It checks for each component: Helm status `deployed`, rollout, ready replicas, endpoints, an image from ECR with an immutable tag, and restart counts. It also checks account-api to customer-api, transaction-api to account-api, and NGINX to both APIs.

### What the smoke tests assert

| Component | Checks |
|---|---|
| customer-api | readiness + liveness UP; `CUST000001` details; KYC present; search returns totals; `/api/v1/info` |
| account-api | readiness; `ACC000000001`; balance; accounts by customer; **by-customer enrichment `customerLookup: OK`** (proves DNS to customer-api) |
| transaction-api | readiness; history for `ACC000000001`; status of `TXN0000000001`; **info shows `account-api: UP`** (proves DNS to account-api) |
| frontend | `/healthz`; SPA served (`id="root"`); **customer, account and transaction APIs through NGINX** |

## 3. Manual exploration

```bash
kubectl -n banking-dev get deploy,rs,pods,svc,endpoints,cm -o wide
kubectl -n banking-dev get events --sort-by=.lastTimestamp | tail -20
helm -n banking-dev list
kubectl -n banking-dev port-forward svc/frontend 8080:8080      # http://localhost:8080
```

UI checklist: DEV badge and version/build/commit in the header; dashboard counters (1,000 / 2,500 / 10,000); customer search "Sharma"; profile with KYC and accounts; account enquiry with balance; transaction history filtered by FAILED shows reasons; transfer > 2,00,000 returns PENDING and one above the balance returns FAILED; Service health shows three UP services and the dependencies.

## Expected resource state (defaults)

| Component | Pods | Requests (DEV) | Typical start-to-Ready |
|---|---|---|---|
| customer-api | 1 | 100m / 384Mi | 25-60 s |
| account-api | 1 | 100m / 384Mi | 25-60 s |
| transaction-api | 1 | 100m / 384Mi | 25-60 s |
| frontend | 1 | 25m / 32Mi | < 5 s |

## If validation fails

Use the decision path: **Pod not created** (admission, quota: scenario 16), then **Pending** (scenario 16), then **ImagePullBackOff** (scenario 14), then **CrashLoopBackOff** (scenario 15), then **Running but not Ready** (scenario 19), then **Ready but smoke test fails** (scenarios 17/20).
