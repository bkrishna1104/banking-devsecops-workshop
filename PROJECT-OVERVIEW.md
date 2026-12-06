# PROJECT OVERVIEW - TechVantageSolutions Banking DevSecOps

**TechVantageSolutions - Enterprise Banking DevSecOps CI/CD Project**

## Purpose

A complete, working CI/CD project for a hypothetical multinational bank ("Vantage Global Bank", fictional), built for a **7-hour instructor-led hands-on workshop**. Students take four applications from commit to a running deployment on an existing Amazon EKS cluster. Every build passes automated quality and security gates, and a failed release rolls back automatically.

## What is delivered

| Deliverable | Qty | Where |
|---|---:|---|
| Internal banking operations portal (React + NGINX) | 1 | `banking-frontend/` |
| Backend microservices (Spring Boot 3.5, Java 21, H2) | 3 | `banking-customer-api/`, `banking-account-api/`, `banking-transaction-api/` |
| GitHub repositories (independently usable) | 4 | one per application, each with its own GitHub Actions workflows |
| GitHub Actions CI/CD workflows | 4 (+4 rollback workflows) | `.github/workflows/ci-cd.yml` and `rollback.yml` in each repository |
| Multi-stage Dockerfiles | 4 | each app repo |
| Amazon ECR repositories | 4 | `scripts/create-ecr-repositories.sh` |
| Helm charts | 4 | `<repo>/helm/<app>/` |
| Kubernetes namespace / environment | 1 / 1 | `banking-dev` / DEV |
| Guided mini-labs | 41 | `student-labs/` |
| Architecture diagrams (Mermaid) | 12 | `architecture/` |
| Documents | 24 | `documentation/` |

## Technology stack

| Layer | Technology |
|---|---|
| Backend | Java 21, Spring Boot 3.5.3, Spring Data JPA, H2 (in-memory), springdoc-openapi 2.8.9, JUnit 5, Mockito, JaCoCo |
| Frontend | React 18.3, Vite 6, Vitest 3, Testing Library, NGINX 1.28 (unprivileged) |
| CI/CD | GitHub Actions (standalone workflows per repository, OIDC to AWS), SonarQube, Gitleaks, Trivy |
| Containers | Docker BuildKit multi-stage builds, Amazon ECR (immutable tags, scan on push) |
| Deployment | Amazon EKS (existing), Helm 3, kubectl, EKS access entries, Kubernetes RBAC |

## Scope boundaries (project constraints)

- The EKS cluster, VPC, subnets, worker nodes and SonarQube **already exist**; GitHub Actions is the CI/CD platform. No Terraform is provided and nothing else is provisioned, except the four ECR repositories and the IAM/RBAC needed for access.
- One environment (**DEV**) in one namespace (**banking-dev**).
- No public exposure. Access is through `kubectl port-forward` or an existing internal ingress.
- All data is **synthetic** and generated at start-up. No real customers, accounts or banking information appear anywhere.

## Training-only architectural compromises (clearly NOT production patterns)

| Compromise | Why it is acceptable here | Production alternative |
|---|---|---|
| H2 in-memory database per service | No database cost or setup; deterministic data | Amazon RDS/Aurora with backups, migrations (Flyway) |
| Data lost on Pod restart; each replica has its own data | Simplicity | Shared durable database |
| Transfers are simulated (no balance changes, no ledger) | Demonstrates flow and states only | Real transaction engine with double-entry ledger, idempotency, sagas |
| No user authentication on the portal/APIs | Focus is CI/CD | OIDC/SAML SSO, mTLS between services, API authorisation |
| Single DEV environment | Fits 7 hours | DEV -> TEST -> UAT -> PROD with promotion and approvals |
| ID allocation via `max(id)+1` | Single replica demo | Database sequences / UUIDs |
| Basic ECR scanning, CRITICAL-only gate by default | Avoids blocking class on base-image noise | Amazon Inspector, HIGH gate, exception workflow |

## How to navigate

1. `QUICKSTART.md` - exact command sequence: configure, build, deploy, validate, clean up.
2. `documentation/` - 24 documents (architecture, setup, explanations, operations, training).
3. `student-labs/` - 41 labs; `documentation/20-STUDENT-LAB-MANUAL.md` is the index.
4. `instructor-guide/` and `documentation/21-INSTRUCTOR-GUIDE.md` - timing, preparation, demo scripts.
5. `VALIDATION-REPORT.md` - what was verified while building this package, and what must still be run in your environment.

## Architecture at a glance

```mermaid
flowchart LR
  dev[Developer] -->|PR / merge| gh[GitHub]
  gh -->|events| ga[GitHub Actions - workflows per repo]
  ga -->|gates| sq[SonarQube / Gitleaks / Trivy]
  ga -->|OIDC| sts[AWS STS]
  ga -->|push| ecr[(Amazon ECR)]
  ga -->|helm| eks
  subgraph eks[EKS - namespace banking-dev]
    fe[frontend :8080] --> ca[customer-api :8081]
    fe --> aa[account-api :8082] --> ca
    fe --> ta[transaction-api :8083] --> aa
  end
  ecr --> eks
```

The full set of 12 diagrams is in `architecture/README.md`. The 24 documents are in `documentation/`.
