# Instructor Run Sheet - 7-Hour Workshop

TechVantageSolutions Banking DevSecOps. Times are a guide. Keep a 5-minute buffer per hour. **LIVE** = students do it now. **PREP** = done before class (see PREPARATION-CHECKLIST.md). **DEMO** = instructor shows it, students watch or follow.

## Hour 01 - Project setup (09:00-10:00)

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-10 | Welcome, goals, business context, training compromises | talk | 01, 02 |
| 10-18 | Architecture walkthrough (diagrams 1-3) | LIVE | LAB-01 |
| 18-28 | Run Customer API locally, Swagger | LIVE | LAB-02 |
| 28-36 | Create and push 4 repos | LIVE | LAB-03 |
| 36-46 | Secrets, variables and environment `dev` | LIVE/PREP | LAB-04 |
| 46-54 | OIDC trust walkthrough; pre-flight | LIVE | LAB-05 |
| 54-60 | ECR + RBAC validation | LIVE | LAB-06 |

## Hour 02 - Continuous Integration

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-8 | Workflow anatomy: events, jobs, steps, permissions (13-WORKFLOW-EXPLAINED) | talk | |
| 8-18 | First manual run, CI only | LIVE | LAB-07 |
| 18-24 | Maven build | LIVE | LAB-08 |
| 24-32 | Broken test in a pull request | LIVE + DEMO | LAB-09 |
| 32-40 | Test reports | LIVE | LAB-10 |
| 40-50 | Inputs and controls | LIVE | LAB-11 |
| 50-58 | Build identity and tags | LIVE | LAB-12 |

## Hour 03 - DevSecOps

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-8 | Shift-left, gate model (diagram 11) | talk | 16 |
| 8-16 | SonarQube project/token | LIVE (token PREP) | LAB-13 |
| 16-24 | SonarQube analysis | LIVE | LAB-14 |
| 24-34 | **Quality gate failure** | DEMO | LAB-15, scenario 6 |
| 34-42 | **Gitleaks leak** | DEMO/LIVE | LAB-16, scenario 7 |
| 42-50 | Trivy fs | LIVE | LAB-17, scenario 8 |
| 50-58 | Gate validation recap | LIVE | LAB-18 |

## Hour 04 - Docker and ECR

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-6 | Image design principles | talk | 12 |
| 6-16 | Dockerfile + local build | LIVE | LAB-19 |
| 16-24 | Secure run | LIVE | LAB-20 |
| 24-30 | Tagging | LIVE | LAB-21 |
| 30-38 | Trivy image | LIVE | LAB-22 |
| 38-44 | ECR login | LIVE | LAB-23 |
| 44-54 | Push + **immutability rejection** | LIVE + DEMO | LAB-24 |

## Hour 05 - Continuous Deployment

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-6 | Kubernetes objects and Helm (diagram 9) | talk | 15 |
| 6-14 | Namespace, **Pod Security rejection**, RBAC | LIVE | LAB-25 |
| 14-22 | Temporary kubeconfig | LIVE | LAB-26 |
| 22-32 | Helm lint/template | LIVE | LAB-27 |
| 32-40 | Workflow deploy through environment dev | LIVE | LAB-28 |
| 40-48 | Probes and rollout | LIVE | LAB-29 |
| 48-54 | Smoke test | LIVE | LAB-30 |
| 54-60 | Helm history | LIVE | LAB-31 |

## Hour 06 - Multi-service pipelines

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-6 | Standalone pipelines: variation points, drift, change process | talk | 14 |
| 6-14 | Diff the workflows, run actionlint + drift check | LIVE | LAB-32 |
| 14-24 | Onboard account-api + DNS proof | LIVE | LAB-33 |
| 24-32 | Onboard transaction-api | LIVE | LAB-34 |
| 32-42 | Node.js pipeline variant (CI-only) | LIVE | LAB-35 |
| 42-52 | Deploy frontend; open portal | LIVE | LAB-36 |

## Hour 07 - End-to-end automation

| Min | Activity | Type | Ref |
|---|---|---|---|
| 0-8 | Branch protection + required checks | LIVE | LAB-37 |
| 8-18 | PR -> merge -> automatic deployment | LIVE | LAB-38 |
| 18-26 | E2E validation | LIVE | LAB-39 |
| 26-38 | **Failure simulation + auto rollback** | DEMO + LIVE | LAB-40, scenarios 19-21 |
| 38-48 | Rollback workflow, final demo | LIVE | LAB-41 |
| 48-55 | Retrospective, interview questions, cleanup decision | talk | 22, 23 |

## Fallbacks

- GitHub/AWS outage: run Hours 2-4 locally (Maven, Docker, Trivy), then show recorded run logs for Hours 5-7.
- Slow cluster: reduce `BANKING_DATA_*` to 200/500/2000 in all three `values-dev.yaml` files.
- Too many students on one namespace: teams own one service each (customer, account, transaction, frontend).
