# TechVantageSolutions Banking - Architecture Diagrams

Editable Mermaid sources are the `.mmd` files in this folder (open in https://mermaid.live, VS Code Mermaid preview, or render with `npx @mermaid-js/mermaid-cli -i <file>.mmd -o <file>.svg`). Every diagram is embedded below so GitHub renders it directly.

## 1. Overall project architecture

Source: [`01-overall-project-architecture.mmd`](01-overall-project-architecture.mmd)

```mermaid
flowchart LR
  dev["Developer / Student"] -->|"push / pull request"| gh["GitHub<br/>4 repositories<br/>(.github/workflows in each)"]
  gh -->|events| gha["GitHub Actions<br/>hosted or self-hosted runner"]
  gha -->|analysis + quality gate| sq["SonarQube<br/>(existing)"]
  gha -->|Gitleaks + Trivy| sec["Security reports<br/>(run artifacts)"]
  gha -->|OIDC token| sts["AWS STS<br/>banking-gha-deployer"]
  gha -->|docker push| ecr
  gha -->|helm upgrade| eks
  subgraph aws["AWS account (existing VPC)"]
    sts
    ecr[("Amazon ECR<br/>banking/*")]
    subgraph eks["Amazon EKS cluster (existing)"]
      subgraph ns["namespace banking-dev"]
        fe["frontend<br/>NGINX :8080"]
        ca["customer-api :8081"]
        aa["account-api :8082"]
        ta["transaction-api :8083"]
      end
    end
  end
  ecr -->|image pull by node role| eks
  emp["Bank employee (student)"] -->|"kubectl port-forward / internal ingress"| fe
```

## 2. Banking application architecture

Source: [`02-banking-application-architecture.mmd`](02-banking-application-architecture.mmd)

```mermaid
flowchart TB
  browser["Browser<br/>React SPA"] -->|"/ , /assets"| nginx
  subgraph fePod["frontend Pod"]
    nginx["NGINX (unprivileged)<br/>static files + reverse proxy"]
  end
  nginx -->|"/api/v1/customers"| cust
  nginx -->|"/api/v1/accounts"| acct
  nginx -->|"/api/v1/transactions, /api/v1/transfers"| txn
  subgraph cust["customer-api (Spring Boot)"]
    c1["Customers + KYC"] --- h1[("H2 in-memory<br/>1,000 customers<br/>1,000 KYC")]
  end
  subgraph acct["account-api (Spring Boot)"]
    a1["Savings + current accounts"] --- h2[("H2 in-memory<br/>2,500 accounts")]
  end
  subgraph txn["transaction-api (Spring Boot)"]
    t1["History + SIMULATED transfers"] --- h3[("H2 in-memory<br/>10,000 transactions")]
  end
  acct -->|"GET /api/v1/customers/{id}"| cust
  txn -->|"GET /api/v1/accounts/{id}"| acct
```

## 3. Microservices communication flow (simulated transfer)

Source: [`03-microservices-communication-flow.mmd`](03-microservices-communication-flow.mmd)

```mermaid
sequenceDiagram
  autonumber
  participant U as Employee (browser)
  participant N as frontend NGINX
  participant T as transaction-api
  participant DNS as CoreDNS
  participant A as account-api
  U->>N: POST /api/v1/transfers {from, to, amount}
  N->>DNS: resolve transaction-api.banking-dev.svc.cluster.local
  DNS-->>N: ClusterIP
  N->>T: POST /api/v1/transfers
  T->>DNS: resolve account-api (search domain banking-dev.svc.cluster.local)
  T->>A: GET /api/v1/accounts/{from}
  A-->>T: account (status, availableBalance)
  T->>A: GET /api/v1/accounts/{to}
  A-->>T: account
  T->>T: decide SUCCESS / PENDING / FAILED (no balance change)
  T-->>N: 201 TransferResponse (simulated=true)
  N-->>U: result rendered with status badge
```

## 4. GitHub Actions CI/CD workflow (3 jobs, 22 steps)

Source: [`04-github-actions-cicd-pipeline.mmd`](04-github-actions-cicd-pipeline.mmd)

```mermaid
flowchart LR
  subgraph b["job: build-and-scan (no cloud credentials)"]
    s1[01 Prepare] --> s2[02 Checkout + identity] --> s3[03 Build] --> s4[04 Unit tests] --> s5[05 Reports + enforce]
    s5 --> s6[06 SonarQube] --> s7{07 Quality gate} --> s8{08 Gitleaks} --> s9{09 Trivy fs}
    s9 --> s10[10 Docker build] --> s11[11 Tag] --> s12{12 Trivy image} --> art[(image artifact)]
  end
  subgraph d["job: deploy (environment dev, OIDC, concurrency banking-dev-app)"]
    s13[13 AWS OIDC auth] --> s14[14 ECR login] --> s15[15 Push] --> s16[16 EKS auth]
    s16 --> s17[17 Helm deploy] --> s18{18 Rollout} --> s19{19 Smoke test}
    s19 --> ok([deployed])
    s17 -.fail.-> rb[20 Helm rollback]
    s18 -.fail.-> rb
    s19 -.fail.-> rb
  end
  art --> s13
  s7 -.fail.-> stop([deploy skipped])
  s8 -.fail.-> stop
  s9 -.fail.-> stop
  s12 -.fail.-> stop
  ok --> n[21 notify job]
  rb --> n
  stop --> n
  c[22 cleanup step in every job]
```

## 5. Per-service GitHub Actions workflows

Source: [`05-per-service-workflow-structure.mmd`](05-per-service-workflow-structure.mmd)

```mermaid
flowchart TB
  subgraph repos["4 repositories - each owns complete standalone workflows"]
    j1["banking-customer-api<br/>ci-cd.yml + rollback.yml (Java)"]
    j2["banking-account-api<br/>ci-cd.yml + rollback.yml (Java)"]
    j3["banking-transaction-api<br/>ci-cd.yml + rollback.yml (Java)"]
    j4["banking-frontend<br/>ci-cd.yml + rollback.yml (Node.js)"]
  end
  subgraph same["Identical in all four"]
    sec["Gitleaks, Trivy fs, Docker build + tag, Trivy image"]
    dep["deploy job: OIDC, ECR, EKS auth, Helm deploy,<br/>rollout validation, smoke test, rollback"]
    post["notify job, cleanup steps, rollback.yml"]
  end
  subgraph diff["Differs per service"]
    envb["env block: APP_NAME, APP_PORT, ECR_REPOSITORY,<br/>HELM_CHART_DIR, SONAR_PROJECT_KEY; concurrency group"]
    build["Toolchain, build, test and Sonar steps<br/>setup-java + Maven vs setup-node + npm"]
  end
  j1 & j2 & j3 & j4 --> same
  j1 & j2 & j3 & j4 --> envb
  j4 --> build
  drift["validation/check_workflow_drift.py<br/>fails if shared sections diverge"] -.-> repos
```

## 6. GitHub Actions to AWS authentication (OIDC)

Source: [`06-github-actions-to-aws-oidc-flow.mmd`](06-github-actions-to-aws-oidc-flow.mmd)

```mermaid
sequenceDiagram
  autonumber
  participant W as deploy job (environment dev)
  participant G as GitHub OIDC provider
  participant STS as AWS STS
  participant ECR as Amazon ECR
  participant EKS as EKS API server
  W->>G: request ID token (permissions id-token write)
  G-->>W: JWT sub=repo:org/banking-customer-api:environment:dev, aud=sts.amazonaws.com
  W->>STS: AssumeRoleWithWebIdentity banking-gha-deployer (session gha-repo-runid, 1h)
  STS->>STS: trust policy checks issuer, audience and exact subject list
  STS-->>W: temporary credentials (masked, never stored)
  W->>ECR: GetAuthorizationToken -> docker login
  W->>EKS: aws eks update-kubeconfig -> temp kubeconfig in RUNNER_TEMP
  W->>EKS: kubectl/helm -> exec plugin runs aws eks get-token
  EKS->>EKS: access entry maps role -> group banking-cicd-deployers
  EKS->>EKS: RBAC Role (banking-dev only) authorises the request
  W->>W: cleanup step deletes kubeconfig - job ends, credentials expire
```

## 7. Docker image publishing to ECR

Source: [`07-docker-image-publishing-to-ecr.mmd`](07-docker-image-publishing-to-ecr.mmd)

```mermaid
flowchart LR
  src["Source @ commit a1b2c3d"] --> b1["Stage 1: build image<br/>maven / node"]
  b1 --> b2["Stage 2: runtime image<br/>JRE alpine / nginx-unprivileged<br/>non-root, labels"]
  b2 --> tag["Local tag<br/>customer-api:1.0.0-42-a1b2c3d"]
  tag --> scan{"Trivy image scan"}
  scan -- "CRITICAL found" --> x([Build fails - no push])
  scan -- clean --> login["aws ecr get-login-password<br/>| docker login"]
  login --> push["docker push<br/>ACCOUNT.dkr.ecr.REGION.amazonaws.com/banking/customer-api:1.0.0-42-a1b2c3d"]
  push --> repo[("ECR repo<br/>IMMUTABLE tags<br/>scan on push<br/>lifecycle policy")]
  repo --> digest["describe-images -> digest recorded in build"]
```

## 8. ECR-to-EKS image-pull flow

Source: [`08-ecr-to-eks-image-pull-flow.mmd`](08-ecr-to-eks-image-pull-flow.mmd)

```mermaid
sequenceDiagram
  autonumber
  participant H as Helm (GitHub Actions deploy job)
  participant API as EKS API server
  participant S as Scheduler
  participant K as kubelet on worker node
  participant R as Amazon ECR
  H->>API: Deployment with image banking/customer-api:1.0.0-42-a1b2c3d
  API->>S: new Pod pending
  S->>K: Pod bound to node
  K->>R: authenticate with NODE IAM role (AmazonEC2ContainerRegistryReadOnly)
  R-->>K: image layers
  K->>K: start container as UID 10001, read-only root FS
  K->>API: startup -> readiness probe passes -> Pod Ready
  Note over K,R: Workflow credentials are NOT used for pulls - wrong node role = ImagePullBackOff
```

## 9. Kubernetes deployment architecture (namespace banking-dev)

Source: [`09-kubernetes-deployment-architecture.mmd`](09-kubernetes-deployment-architecture.mmd)

```mermaid
flowchart TB
  subgraph ns["namespace banking-dev (Pod Security: restricted)"]
    direction TB
    subgraph c["customer-api release"]
      cd["Deployment<br/>RollingUpdate 1/0"] --> cp["Pod :8081<br/>startup/readiness/liveness"]
      cs["Service ClusterIP :8081"] --> cp
      cc["ConfigMap"] -.envFrom.-> cp
      csa["ServiceAccount<br/>no token"] -.-> cp
    end
    subgraph a["account-api release"]
      ad["Deployment"] --> ap["Pod :8082"]
      as["Service :8082"] --> ap
    end
    subgraph t["transaction-api release"]
      td["Deployment"] --> tp["Pod :8083"]
      ts["Service :8083"] --> tp
    end
    subgraph f["frontend release"]
      fd["Deployment"] --> fp["Pod :8080 NGINX"]
      fs["Service :8080"] --> fp
    end
    opt["Optional per chart:<br/>HPA, PDB, NetworkPolicy, Helm test Pod"]
    rbac["Role + RoleBinding<br/>banking-cicd-deployer"]
  end
  fp --> cs & as & ts
  ap --> cs
  tp --> as
```

## 10. Helm deployment and rollback flow

Source: [`10-helm-deployment-and-rollback-flow.mmd`](10-helm-deployment-and-rollback-flow.mmd)

```mermaid
flowchart TB
  start([Helm Deploy stage]) --> prev["helm history --max 1<br/>PREVIOUS_REVISION = 7"]
  prev --> lint["helm lint + helm template"]
  lint --> up["helm upgrade --install --wait --timeout 6m<br/>creates revision 8"]
  up -->|Pods Ready| ro{"Rollout validation<br/>image matches, endpoints"}
  up -->|timeout / error| fail
  ro -->|ok| smoke{"Smoke test<br/>port-forward + curl"}
  ro -->|fail| fail
  smoke -->|ok| done([Revision 8 live])
  smoke -->|fail| fail["post failure"]
  fail --> chk{"DEPLOY_STARTED and<br/>ROLLBACK_ON_FAILURE?"}
  chk -->|no| keep([Leave for investigation])
  chk -->|"yes, previous exists"| rb["helm rollback release 7 --wait<br/>creates revision 9 = copy of 7"]
  chk -->|"yes, first install"| keep
  rb --> verify["kubectl rollout status"] --> rbdone([Service restored, build FAILED])
```

## 11. DevSecOps security gates

Source: [`11-devsecops-security-gates.mmd`](11-devsecops-security-gates.mmd)

```mermaid
flowchart LR
  code["Commit"] --> g1{"Unit tests<br/>JUnit / Vitest"}
  g1 -->|pass| g2{"SonarQube<br/>quality gate"}
  g2 -->|OK| g3{"Gitleaks<br/>secrets"}
  g3 -->|none| g4{"Trivy fs<br/>deps + secrets"}
  g4 -->|"no fixable CRITICAL"| build["Docker build"]
  build --> g5{"Trivy image<br/>OS + libs"}
  g5 -->|"no fixable CRITICAL"| push["Push to ECR<br/>(scan on push)"]
  push --> g6{"Pod Security<br/>restricted"}
  g6 --> g7{"Rollout +<br/>smoke test"}
  g7 -->|pass| live([Deployed])
  g1 -->|fail| blocked([Blocked])
  g2 -->|ERROR| blocked
  g3 -->|leak| blocked
  g4 -->|vuln| blocked
  g5 -->|vuln| blocked
  g7 -->|fail| rollback([Rolled back])
```

## 12. End-to-end: developer commit to running application

Source: [`12-end-to-end-commit-to-deployment.mmd`](12-end-to-end-commit-to-deployment.mmd)

```mermaid
sequenceDiagram
  autonumber
  actor Dev as Developer
  participant GH as GitHub (PR + branch protection)
  participant GA as GitHub Actions
  participant SQ as SonarQube
  participant AWS as AWS STS + ECR
  participant K as EKS (banking-dev)
  Dev->>GH: push branch, open pull request
  GH->>GA: pull_request event -> build-and-scan (no secrets for cloud)
  GA->>SQ: analysis + quality gate
  GA-->>GH: required check green
  Dev->>GH: merge to main
  GH->>GA: push event -> build-and-scan -> deploy (environment dev)
  GA->>AWS: OIDC AssumeRoleWithWebIdentity, push 1.0.1-43-9f8e7d6
  GA->>K: helm upgrade --install --wait
  K->>AWS: nodes pull image from ECR
  GA->>K: rollout validation + smoke test via port-forward
  GA-->>Dev: job summary / Slack: success (or failure + automatic rollback)
```
