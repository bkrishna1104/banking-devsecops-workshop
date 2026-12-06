# 02 - Business Requirements

## Business context (fictional)

Vantage Global Bank operates branches and operations centres in India, the UK, Singapore, the UAE, North America and Australia. Operations staff need **one internal portal** to answer customer enquiries, check KYC status, look up accounts and balances, and monitor transactions. The bank's DevOps team must deliver changes to this portal **quickly and safely**, with security controls that satisfy internal audit.

> Everything in this project is fictional and synthetic. Names are random combinations, e-mails use the reserved `example.com` domain, phone numbers use a `+00 00000` block, and document numbers are masked (`XXXX1234`).

## Users

| Persona | Needs |
|---|---|
| Customer service officer | Find a customer by ID, name, e-mail or city; see profile and KYC status |
| Account operations officer | View accounts of a customer, balances, account status (savings/current) |
| Transaction monitoring analyst | Review transaction history, filter by status (SUCCESS / PENDING / FAILED), see failure reasons |
| Operations supervisor | Demonstrate the transfer workflow (simulated), check service health and deployed versions |
| DevOps engineer (student) | Build, scan, publish and deploy the portal through an automated pipeline |

## Functional requirements

| ID | Requirement | Component |
|---|---|---|
| FR-01 | Retrieve customer details by ID | customer-api `GET /api/v1/customers/{id}` |
| FR-02 | Search customers (ID, name, e-mail, city) with paging | customer-api `GET /api/v1/customers?q=` |
| FR-03 | Register fictional customers (KYC starts PENDING) | customer-api `POST /api/v1/customers` |
| FR-04 | Retrieve KYC status | customer-api `GET /api/v1/customers/{id}/kyc` |
| FR-05 | Update customer contact details / segment | customer-api `PUT /api/v1/customers/{id}` |
| FR-06 | Retrieve account details, balances and status | account-api `GET /api/v1/accounts/{id}[/balance|/status]` |
| FR-07 | Retrieve accounts by customer ID (enriched via customer-api) | account-api `GET /api/v1/accounts?customerId=`, `/by-customer/{id}` |
| FR-08 | Support SAVINGS and CURRENT accounts | account-api |
| FR-09 | Transaction history and search by account/status | transaction-api `GET /api/v1/transactions` |
| FR-10 | Transaction status look-up | transaction-api `GET /api/v1/transactions/{id}/status` |
| FR-11 | Simulate fund transfers with SUCCESS, PENDING and FAILED outcomes | transaction-api `POST /api/v1/transfers` (validates via account-api) |
| FR-12 | Employee dashboard, DEV indicator, version info, service health | frontend |

### Simulated transfer rules

1. Source/destination must exist, else **FAILED**.
2. Source must be ACTIVE; destination must not be FROZEN/CLOSED, else **FAILED**.
3. Same currency only, else **FAILED**.
4. Amount above available balance, then **FAILED** ("Insufficient available balance").
5. Amount above the review threshold (default INR 2,00,000, configurable), then **PENDING** ("held for manual review").
6. Otherwise **SUCCESS**. Balances are **never** changed.

## Dataset requirements

| Dataset | Default records | Rule shared by all services |
|---|---:|---|
| Customers | 1,000 | `CUST000001` ... |
| KYC records | 1,000 | one per customer |
| Accounts | 2,500 | account N belongs to customer ((N-1) mod customers)+1 |
| Transactions | 10,000 | transaction N belongs to account ((N-1) mod accounts)+1 |

Sizes are configurable (`BANKING_DATA_CUSTOMERS`, `..._ACCOUNTS`, `..._TRANSACTIONS`, `..._SEED`). They **must be identical** in all three backends so IDs line up. Data is generated deterministically at start-up, before the Pod reports Ready.

> **H2 in-memory data is not durable.** Every Pod restart regenerates the seed data and loses registrations and simulated transfers. Each replica has its own copy. This is unsuitable for production banking.

## Non-functional requirements

| ID | Requirement | How it is met |
|---|---|---|
| NFR-01 | No public exposure | ClusterIP Services; access via port-forward/internal ingress; NGINX proxies APIs |
| NFR-02 | Least privilege | Namespace-scoped RBAC, scoped IAM policies, non-root containers, Pod Security "restricted" |
| NFR-03 | No secrets in code | GitHub secrets, OIDC (no AWS keys anywhere), Gitleaks gate |
| NFR-04 | Traceability | Image tag = version-build-commit; OCI labels; Helm release descriptions |
| NFR-05 | Quality and security gates block deployment | Unit tests, SonarQube gate, Gitleaks, Trivy fs + image |
| NFR-06 | Zero-downtime rollout and fast recovery | RollingUpdate maxUnavailable 0, probes, automatic Helm rollback |
| NFR-07 | Reproducibility | Pinned dependency and base-image versions, `npm ci`, Helm charts in Git |
| NFR-08 | Classroom-friendly cost | H2, 1 replica, optional HPA/PDB/NetworkPolicy, small resource requests |
