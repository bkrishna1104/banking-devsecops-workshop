# TECHVANTAGESOLUTIONS - Banking DevSecOps CI/CD Project

**Enterprise banking CI/CD on GitHub Actions, Docker, Amazon ECR, Helm and Amazon EKS - a 7-hour hands-on workshop.**

*Edition: GitHub Actions. Each repository carries complete standalone workflows (`.github/workflows/ci-cd.yml` + `rollback.yml`). AWS access uses GitHub OIDC, so no access keys exist anywhere. `validation/check_workflow_drift.py` keeps the four copies consistent.*

An internal banking operations portal (React + NGINX) and three Spring Boot microservices (customers & KYC, accounts, transactions), all running on **synthetic data**. Each component is delivered by a 22-step DevSecOps workflow: build, test, SonarQube quality gate, Gitleaks, Trivy, multi-stage Docker build, immutable ECR images, Helm deployment to the existing EKS cluster through a protected `dev` environment, rollout validation, smoke tests and automatic rollback.

```text
TECHVANTAGESOLUTIONS-BANKING-DEVSECOPS/
├── README.md, PROJECT-OVERVIEW.md, QUICKSTART.md, VALIDATION-REPORT.md
├── docker-compose.yml                local all-in-one run
├── banking-customer-api/             Spring Boot :8081  (each repo: .github/workflows, Dockerfile, Helm chart)
├── banking-account-api/              Spring Boot :8082  -> customer-api
├── banking-transaction-api/          Spring Boot :8083  -> account-api   (simulated transfers)
├── banking-frontend/                 React + NGINX :8080 -> all APIs
├── aws/iam/  aws/ecr/  aws/eks-access/   GitHub OIDC trust + least-privilege IAM, ECR lifecycle, EKS access + RBAC
├── scripts/                          preflight, environment/deployment validation, ECR, smoke test, cleanup, runner tools
├── architecture/                     12 Mermaid diagrams (+ README rendering them)
├── documentation/                    24 documents + resource reference appendix
├── student-labs/                     LAB-01 ... LAB-41
├── instructor-guide/                 run sheet + preparation checklist
└── validation/                       offline validation suite used to verify this package
```

## Start here

| You are | Read |
|---|---|
| Instructor preparing the class | `documentation/21-INSTRUCTOR-GUIDE.md`, `instructor-guide/`, `documentation/07-PREREQUISITES.md` |
| Platform admin | `QUICKSTART.md` sections 1-2, `documentation/09`, `10`, `11` |
| Student | `documentation/20-STUDENT-LAB-MANUAL.md`, then `student-labs/LAB-01.md` |
| Reviewer | `PROJECT-OVERVIEW.md`, `VALIDATION-REPORT.md` |

## Ground rules

- **One environment (DEV), one namespace (`banking-dev`)**, existing EKS/VPC/SonarQube, GitHub Actions as CI/CD; no Terraform.
- **No public exposure**: ClusterIP only; use `kubectl port-forward` or an existing internal ingress.
- **No hard-coded secrets or account IDs**: GitHub secrets/variables, OIDC (1-hour AWS sessions, no keys), discovered account ID.
- **Synthetic data only**; transfers are simulated; H2 in-memory data is lost on Pod restart. Training compromises are listed in `documentation/01-PROJECT-OVERVIEW.md`.

TechVantageSolutions - DevOps & DevSecOps Training.
