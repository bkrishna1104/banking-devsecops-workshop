# 15 - Helm Charts Explained

Four independent charts with the **same template set** (`<repo>/helm/<app>/`). Differences live only in `values.yaml` / `values-dev.yaml`. Diagrams: [9](../architecture/09-kubernetes-deployment-architecture.mmd), [10](../architecture/10-helm-deployment-and-rollback-flow.mmd).

## Files

| File | What it is | Key points |
|---|---|---|
| `Chart.yaml` | Chart metadata | `apiVersion: v2`; `version` = chart version (bump on template change); `appVersion` default label; `kubeVersion >=1.27` |
| `values.yaml` | Environment-neutral defaults | Every knob documented inline |
| `values-dev.yaml` | DEV overrides | 1 replica, smaller requests, optional features off |
| `templates/_helpers.tpl` | Named templates | `banking.fullname` is the **chart name** (DNS contract); recommended `app.kubernetes.io/*` labels; `banking.image` uses `required` so a missing repository/tag fails fast |
| `templates/deployment.yaml` | Deployment | probes, resources, security contexts, RollingUpdate, emptyDir volumes, `checksum/config` annotation, `enableServiceLinks: false` |
| `templates/service.yaml` | ClusterIP Service | named port `http` |
| `templates/configmap.yaml` | Non-secret env config | values passed through `tpl` (e.g. `{{ .Release.Namespace }}`), plus build number/commit |
| `templates/serviceaccount.yaml` | Workload identity | token not mounted; annotations for IRSA if ever needed |
| `templates/hpa.yaml` | autoscaling/v2 HPA | **optional** `autoscaling.enabled`; Deployment omits `replicas` when on |
| `templates/pdb.yaml` | policy/v1 PDB | **optional**; only with >= 2 replicas |
| `templates/networkpolicy.yaml` | Ingress allow-list | **optional**; allowed client apps + Helm test Pods + extra peers |
| `templates/tests/test-connection.yaml` | Helm test Pod | curls the Service by DNS name; restricted-compliant |
| `templates/NOTES.txt` | Post-install help | rollout, port-forward, test and rollback commands |
| `.helmignore` | Packaging exclusions | |

## How the main features are implemented

| Requirement | Where | Detail |
|---|---|---|
| ClusterIP + DNS | service.yaml | Service name = chart name: `customer-api`, `account-api`, `transaction-api`, `frontend` |
| Readiness / liveness / startup probes | values `*Probe` | Backends: Actuator groups; startup allows up to 5 min (60 x 5 s) for JVM + seeding. Frontend: `/healthz` |
| Requests / limits | values `resources` | Backends DEV: 100m/384Mi requested, 1 CPU / 640Mi limit. Frontend DEV: 25m/32Mi, 200m/128Mi |
| Non-root security context | `podSecurityContext`, `securityContext` | runAsNonRoot, fixed UID (10001 / 101), `readOnlyRootFilesystem`, drop ALL capabilities, no privilege escalation, RuntimeDefault seccomp |
| Writable paths | `writableDirs` | emptyDir `/tmp` (and `/etc/nginx/conf.d` for the frontend), with size limits |
| Rolling update | `rollingUpdate` | `maxSurge: 1`, `maxUnavailable: 0`: a new Pod must be Ready before an old one stops |
| ConfigMap configuration | `config` map | rendered into ConfigMap, `envFrom`; checksum annotation restarts Pods on change |
| Image repository/tag | `image.*` | set by pipeline with `--set` / `--set-string` |
| Replica count | `replicaCount` | ignored when HPA enabled |
| Release versioning | Helm revisions | `--history-max 10`; the workflow writes `--description "GitHub Actions <repo> run <n> commit <sha>"` |
| Rollback | `helm rollback` | see 19-ROLLBACK-PROCEDURE.md |
| Deployment timeout | `progressDeadlineSeconds: 300` + Helm `--timeout 6m` | Kubernetes marks rollout failed; Helm stops waiting |
| Namespace isolation | `{{ .Release.Namespace }}` everywhere | combined with namespaced RBAC and optional NetworkPolicy |

## Values precedence

`values.yaml` < `-f values-dev.yaml` < `--set`. Maps merge key by key; lists replace. The pipeline always passes both files plus image/build `--set`s.

## Validate every chart

```bash
cd banking-customer-api
helm lint helm/customer-api -f helm/customer-api/values-dev.yaml --set image.repository=r --set image.tag=1.0.0-1-abcdef0
helm template customer-api helm/customer-api -n banking-dev -f helm/customer-api/values-dev.yaml \
  --set image.repository=r --set image.tag=1.0.0-1-abcdef0 > /tmp/out.yaml
kubectl apply --dry-run=server -n banking-dev -f /tmp/out.yaml    # server-side schema + admission (Pod Security)
# optional: kubeconform -strict -summary /tmp/out.yaml
```

The pipeline runs `helm lint` and `helm template` before every upgrade. `validation/validate_charts.py` renders all charts in DEV and "all optional features" modes and validates them against the Kubernetes 1.31 schemas.

## What happens when it fails

A missing required value means the render fails before anything is applied. Pods not Ready within the timeout make the Helm release `failed`, and the pipeline rolls back. A stuck `pending-upgrade` is scenario 18.

## Production best practices

Publish charts to an OCI registry (ECR supports Helm OCI artefacts), version charts independently, use `values.schema.json` for input validation, render with `--validate`, enable PDB + HPA + topology spread with >= 2 replicas, use External Secrets / Secrets Store CSI for secrets, and consider GitOps (Argo CD) for promotion.
