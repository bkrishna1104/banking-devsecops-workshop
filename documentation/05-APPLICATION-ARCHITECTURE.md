# 05 - Application Architecture

Diagrams: [2 - application](../architecture/02-banking-application-architecture.mmd), [3 - communication flow](../architecture/03-microservices-communication-flow.mmd).

## Components

| Component | Port | Kubernetes Service (DNS) | Depends on | Data |
|---|---:|---|---|---|
| frontend | 8080 | `frontend` | customer-api, account-api, transaction-api | none |
| customer-api | 8081 | `customer-api` | - | customers, KYC |
| account-api | 8082 | `account-api` | customer-api | accounts |
| transaction-api | 8083 | `transaction-api` | account-api | transactions |

## Service-to-service communication with Kubernetes DNS

1. Every Service gets a DNS record `<service>.<namespace>.svc.cluster.local` that resolves to its ClusterIP.
2. Pods get `/etc/resolv.conf` with `search banking-dev.svc.cluster.local svc.cluster.local cluster.local`. So inside `banking-dev`, the short name `customer-api` resolves.
3. kube-proxy (iptables/IPVS) forwards ClusterIP traffic to a **Ready** Pod endpoint.
4. account-api therefore uses `http://customer-api:8081`, and transaction-api uses `http://account-api:8082`.
5. **Exception - NGINX:** its runtime `resolver` ignores search domains, so the frontend uses FQDNs such as `customer-api.banking-dev.svc.cluster.local:8081`. Helm renders these from `{{ .Release.Namespace }}`.

## Request flow example: customer profile screen

1. Browser `GET /api/v1/customers/CUST000042` goes to NGINX and is proxied to customer-api.
2. Browser `GET /api/v1/customers/CUST000042/kyc` goes to NGINX and is proxied to customer-api.
3. Browser `GET /api/v1/accounts/by-customer/CUST000042` goes to NGINX and then account-api. account-api calls customer-api `GET /api/v1/customers/CUST000042` (DNS) and merges the results.

The three calls run in parallel (`Promise.allSettled`), so a failure in one does not hide the others.

## Why each microservice owns its data

- Independent deployability: a schema change in accounts never requires redeploying customers.
- The cost here is that cross-service data is consistent only through **shared deterministic ID rules**, which every generator implements identically. Tests verify the rule in each service.

## Startup sequence of a backend Pod

1. The JVM starts and the Spring context loads. Hibernate creates the H2 schema (`ddl-auto: create`).
2. `DataInitializer` (ApplicationRunner) batch-inserts synthetic data (about 1-3s for defaults).
3. Spring publishes `ApplicationReadyEvent`, and the readiness state becomes `ACCEPTING_TRAFFIC`.
4. The startup probe (`/actuator/health/liveness`) succeeds, then readiness passes and the Pod is added to the Service endpoints.

## Checkpoint questions (Lab 01)

1. Which component calls customer-api, and with which URL?
2. Why can the browser never call account-api directly?
3. What happens to a customer registered through the API when the customer-api Pod restarts?

*Answers: account-api via `http://customer-api:8081` (and NGINX). The Services are ClusterIP-only and the browser only knows the NGINX origin. The customer is lost, because H2 is in-memory.*
