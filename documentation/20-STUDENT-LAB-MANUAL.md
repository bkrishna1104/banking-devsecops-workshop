# 20 - Student Lab Manual

TechVantageSolutions Banking DevSecOps Workshop - 41 guided mini-labs over 7 hours.

**Legend.** LIVE = performed by students during the session. Items marked *Prepared before the workshop* in each lab are done by the instructor in advance (see 21-INSTRUCTOR-GUIDE.md). OPTIONAL items are advanced exercises for fast finishers.

**Conventions.** Commands run from the project root unless a `cd` is shown. `<org>`, `<sonarqube>` and similar placeholders come from your instructor. Never paste real credentials into commands or files.


## Hour 01 - Project setup

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-01](../student-labs/LAB-01.md) | Business requirements and architecture walkthrough | LIVE | 8 |
| [LAB-02](../student-labs/LAB-02.md) | Source code walkthrough and local Customer API run | LIVE | 10 |
| [LAB-03](../student-labs/LAB-03.md) | GitHub repository setup | LIVE | 8 |
| [LAB-04](../student-labs/LAB-04.md) | Secrets, variables and the dev environment | LIVE | 10 |
| [LAB-05](../student-labs/LAB-05.md) | AWS trust: GitHub OIDC instead of access keys | LIVE | 8 |
| [LAB-06](../student-labs/LAB-06.md) | ECR and EKS access validation | LIVE | 8 |

## Hour 02 - Continuous Integration

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-07](../student-labs/LAB-07.md) | First workflow run (CI only) | LIVE | 10 |
| [LAB-08](../student-labs/LAB-08.md) | Build step and dependency caching | LIVE | 6 |
| [LAB-09](../student-labs/LAB-09.md) | Unit tests and a failing pull request | LIVE | 8 |
| [LAB-10](../student-labs/LAB-10.md) | Publishing test reports and coverage | LIVE | 8 |
| [LAB-11](../student-labs/LAB-11.md) | Workflow inputs and controls | LIVE | 10 |
| [LAB-12](../student-labs/LAB-12.md) | Build identity: commit SHA, run number, immutable tag | LIVE | 8 |

## Hour 03 - DevSecOps

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-13](../student-labs/LAB-13.md) | SonarQube project and token | LIVE | 8 |
| [LAB-14](../student-labs/LAB-14.md) | SonarQube analysis step | LIVE | 8 |
| [LAB-15](../student-labs/LAB-15.md) | Quality gate (LIVE failure demo) | LIVE | 10 |
| [LAB-16](../student-labs/LAB-16.md) | Gitleaks secret scanning (LIVE failure demo) | LIVE | 8 |
| [LAB-17](../student-labs/LAB-17.md) | Trivy filesystem and dependency scan | LIVE | 8 |
| [LAB-18](../student-labs/LAB-18.md) | Security gate validation | LIVE | 8 |

## Hour 04 - Docker and ECR

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-19](../student-labs/LAB-19.md) | Multi-stage Dockerfile walkthrough and local build | LIVE | 10 |
| [LAB-20](../student-labs/LAB-20.md) | Run the container securely | LIVE | 8 |
| [LAB-21](../student-labs/LAB-21.md) | Image versioning and tagging strategy | LIVE | 6 |
| [LAB-22](../student-labs/LAB-22.md) | Trivy image scanning | LIVE | 8 |
| [LAB-23](../student-labs/LAB-23.md) | ECR authentication | LIVE | 6 |
| [LAB-24](../student-labs/LAB-24.md) | Push to ECR and prove tag immutability | LIVE | 8 |

## Hour 05 - Continuous Deployment

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-25](../student-labs/LAB-25.md) | Namespace, Pod Security and RBAC review | LIVE | 8 |
| [LAB-26](../student-labs/LAB-26.md) | EKS authentication and temporary kubeconfig | LIVE | 8 |
| [LAB-27](../student-labs/LAB-27.md) | Helm chart walkthrough: lint and template | LIVE | 10 |
| [LAB-28](../student-labs/LAB-28.md) | Deploy the Customer API with the workflow | LIVE | 8 |
| [LAB-29](../student-labs/LAB-29.md) | Rollout validation and probes | LIVE | 8 |
| [LAB-30](../student-labs/LAB-30.md) | Smoke testing through port-forward | LIVE | 6 |
| [LAB-31](../student-labs/LAB-31.md) | Helm history and release inspection | LIVE | 6 |

## Hour 06 - Multi-service pipelines

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-32](../student-labs/LAB-32.md) | Pipeline standardisation across four workflows | LIVE | 8 |
| [LAB-33](../student-labs/LAB-33.md) | Onboard the Account API | LIVE | 10 |
| [LAB-34](../student-labs/LAB-34.md) | Onboard the Transaction API | LIVE | 8 |
| [LAB-35](../student-labs/LAB-35.md) | The Node.js workflow variant (CI-only run) | LIVE | 10 |
| [LAB-36](../student-labs/LAB-36.md) | Deploy the frontend and open the portal | LIVE | 10 |

## Hour 07 - End-to-end automation

| Lab | Title | Mode | Minutes |
|---|---|---|---|
| [LAB-37](../student-labs/LAB-37.md) | Branch protection and required checks | LIVE | 8 |
| [LAB-38](../student-labs/LAB-38.md) | Source code change to automated deployment | LIVE | 10 |
| [LAB-39](../student-labs/LAB-39.md) | End-to-end application validation | LIVE | 8 |
| [LAB-40](../student-labs/LAB-40.md) | Deployment failure simulation and automatic rollback | LIVE | 12 |
| [LAB-41](../student-labs/LAB-41.md) | Manual rollback workflow and final demonstration | LIVE | 10 |

## Practice exercises (outside the live session)

Work through the troubleshooting scenarios marked "Student practice" in 18-TROUBLESHOOTING-GUIDE.md. For each: reproduce the symptom in banking-dev (or reason through it), run the investigation commands, write down the root cause and the fix, then answer the interview questions.

## Optional advanced exercises

1. Enable `networkPolicy.enabled=true` for all four charts and prove that a Pod without an allowed label cannot reach customer-api.
2. Enable HPA + PDB for the frontend (2 replicas) and drain a node while the portal stays available.
3. Deploy by digest: change the workflow to pass `image.tag=<tag>@<digest>`.
4. Convert the four ci-cd.yml files into one reusable workflow (on: workflow_call) and compare maintainability.
5. Pin every third-party action to a full commit SHA and add a Dependabot config for github-actions.
