# 22 - Interview Questions and Answers

Topic questions below; another 44 scenario-based questions sit at the end of every scenario in 18-TROUBLESHOOTING-GUIDE.md.

## GitHub Actions and pipelines

1. **Workflow, job, step, action, runner - define each.** A workflow (YAML in `.github/workflows`) is triggered by events; it contains jobs that run on runners (in parallel unless linked with `needs`); jobs contain steps that run shell commands or reusable actions.
2. **How do you stop a failed security scan from deploying?** Gates run in the `build-and-scan` job; the `deploy` job `needs` it, so any failure skips deployment and no image is pushed.
3. **How do you prevent two runs deploying the same service concurrently?** A job-level `concurrency` group (`banking-dev-<app>`, `cancel-in-progress: false`), shared with the rollback workflow.
4. **How are secrets kept out of logs and code?** Encrypted secrets/variables, environment-scoped secrets, automatic masking, passing values via `env:` rather than `${{ }}` inside scripts, and OIDC so no cloud keys exist.
5. **What is `permissions:` for?** It scopes the automatic `GITHUB_TOKEN`; least privilege by default (`contents: read`) and `id-token: write` only for the job that needs OIDC.
6. **How are runs traced to source?** Image tag `version-run-sha`, OCI labels (revision, run URL), job summary, Helm release description, environment deployment history.
7. **Hosted vs self-hosted runners?** Hosted: zero maintenance, clean per job, internet-facing. Self-hosted: reach private networks, custom hardware, but must be patched and preferably ephemeral.

## Pipeline standardisation

8. **Four services each have their own workflow. How do you stop them drifting apart?** Generate them from one reference, keep documented variation points only, and run an automated drift check (here `check_workflow_drift.py`) in PR checks.
9. **When would you introduce reusable workflows instead?** When the number of services or teams grows, pipeline changes are frequent, or gates must be enforced centrally (reusable workflows, composite actions, organisation rulesets / required workflows).
10. **How do you test a workflow change without breaking main?** actionlint, a pull request (runs build-and-scan only), `workflow_dispatch` with `deploy: false`, then roll out to the lowest-risk service first.

## Docker and ECR

11. **Why multi-stage builds?** Smaller, safer runtime images; build tools and caches stay in the build stage.
12. **How do you make a container non-root and verify it?** `USER 10001` in the Dockerfile + `runAsNonRoot`/`runAsUser` in Kubernetes; `docker inspect --format '{{.Config.User}}'`, `kubectl exec -- id`.
13. **Why are ECR tags immutable here?** A tag always maps to one digest: tested equals deployed, rollbacks are deterministic, no silent overwrite.
14. **Mutable `latest` - what goes wrong?** Different nodes may run different images; rollback impossible; no audit of what ran.
15. **Who needs which ECR permissions?** CI: auth token + push/pull on its repos. Nodes: pull only. Admins: create/delete/lifecycle.

## Kubernetes and Helm

16. **Readiness vs liveness vs startup probe?** Readiness controls traffic; liveness restarts hung containers; startup delays liveness during slow start.
17. **How does service discovery work between microservices?** Service DNS names via CoreDNS; short names resolve within the namespace thanks to search domains.
18. **Why `maxUnavailable: 0`?** Old Pods keep serving until new ones are Ready: zero-downtime rollouts.
19. **What does `checksum/config` do?** Changes the Pod template when the ConfigMap changes, triggering a rolling restart.
20. **Helm `--wait` vs `--atomic`?** `--wait` waits for readiness; `--atomic` also auto-rolls back on failure. This project uses explicit rollback to also cover post-deploy smoke failures.
21. **Where does Helm 3 store release state?** Secrets in the release namespace (`sh.helm.release.v1.<name>.v<rev>`).
22. **How do you make HPA/PDB/NetworkPolicy optional?** `{{- if .Values.x.enabled }}` around each template; omit `replicas` when HPA is on.
23. **What is Pod Security Admission "restricted"?** Namespace-level enforcement requiring non-root, no privilege escalation, dropped capabilities, seccomp RuntimeDefault.

## AWS IAM and EKS access

24. **Explain EKS access entries.** IAM principal mapped to Kubernetes username/groups (authentication) via the EKS API, replacing the aws-auth ConfigMap; optional access policies or RBAC provide authorisation.
25. **Why not give the CI role AmazonEKSClusterAdminPolicy?** Blast radius: a compromised pipeline would control every namespace and cluster-scoped resource.
26. **How does GitHub Actions get AWS credentials without storing keys?** The job requests an OIDC token (`id-token: write`); STS `AssumeRoleWithWebIdentity` validates issuer, audience and subject (`repo:<org>/<repo>:environment:dev`) against the role trust policy and returns 1-hour credentials.
27. **What is IRSA / EKS Pod Identity?** Mechanisms giving a Kubernetes ServiceAccount an IAM role with temporary credentials: workload identity for Pods.
28. **Difference between node IAM role and workload identity?** Node role is used by kubelet (image pulls, CNI); workload identity is per Pod/ServiceAccount for application AWS calls.

## DevSecOps

29. **Shift left - examples in this project?** Unit tests, SonarQube, Gitleaks and Trivy run before any artefact is published.
30. **SAST vs SCA vs secret scanning vs image scanning?** Source code flaws (SonarQube); vulnerable dependencies (Trivy fs); leaked credentials (Gitleaks); OS + library CVEs in the shipped image (Trivy image).
31. **What would you do with an unfixed CRITICAL CVE?** Assess exploitability, mitigate (config, network), track with owner/expiry, monitor for fix; do not silently ignore.
32. **How do you handle a leaked secret?** Revoke/rotate immediately, purge from history, audit usage (CloudTrail), add prevention (pre-commit, gates).

## Design and operations

33. **Why database-per-service, and the cost?** Independent deployment and scaling; cost is distributed consistency (here: shared deterministic ID rules; in production: events/sagas).
34. **Why is H2 unacceptable for production banking?** Not durable, not shared between replicas, no backup/HA, no audit trail.
35. **How do you design a safe rollback with database changes?** Expand/contract migrations: schema compatible with both old and new versions.
36. **What do smoke tests add over health checks?** They prove business functionality (real data, real dependencies) rather than just process liveness.
