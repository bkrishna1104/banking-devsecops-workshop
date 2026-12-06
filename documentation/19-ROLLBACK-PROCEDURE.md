# 19 - Rollback Procedure

Diagram: [10 - Helm deployment and rollback](../architecture/10-helm-deployment-and-rollback-flow.mmd).

## Automatic rollback (ci-cd.yml, deploy job)

1. Step "17 Helm deploy" records `PREVIOUS_REVISION` (`helm history --max 1`) and writes `DEPLOY_STARTED=true` to `$GITHUB_ENV` just before the upgrade.
2. Step 17, 18 (rollout validation) or 19 (smoke test) fails.
3. Step "20 Rollback on failure" (`if: failure() && env.DEPLOY_STARTED == 'true' && env.ROLLBACK_ON_FAILURE == 'true'`) runs:
   - nothing deployed yet: no action;
   - `ROLLBACK_ON_FAILURE=false`: leave it for investigation;
   - previous revision exists: `helm rollback <release> <rev> --wait --timeout 5m`, then `kubectl rollout status`, then print history;
   - first installation: no target, so print status and leave it.
4. The run stays **FAILED** (a rollback is a recovery, not a success). The job summary shows `ROLLED BACK ... to revision N`.

## Manual rollback - rollback workflow (preferred)

Actions > "<app> rollback" > Run workflow (revision empty = previous, reason required), or:

```bash
gh workflow run rollback.yml --repo <org>/banking-customer-api -f reason="bad release 1.0.3-57" [-f revision=12]
gh run watch --repo <org>/banking-customer-api
```

It uses the same OIDC role, the `dev` environment and the same concurrency group as deployments, so it never races a running deploy. It runs a smoke test afterwards and records actor, reason and image in the job summary.

## Manual rollback - from a terminal

```bash
NS=banking-dev; REL=customer-api
helm -n $NS history $REL                                   # pick the last good revision (STATUS superseded/deployed)
helm -n $NS get values $REL --revision <REV>               # confirm image tag of that revision
helm -n $NS rollback $REL <REV> --wait --timeout 5m
kubectl -n $NS rollout status deploy/$REL --timeout=300s
bash banking-customer-api/scripts/smoke-test.sh --app $REL --namespace $NS
```

Roll back **in reverse dependency order** if several services changed together: frontend, then transaction-api, then account-api, then customer-api. With independent, backward-compatible APIs (the design goal) a single service can usually be rolled back alone.

## Emergency: Kubernetes-level rollback

Only when Helm itself is broken (e.g. release Secrets damaged):

```bash
kubectl -n banking-dev rollout undo deploy/customer-api
```

This leaves Helm's view out of sync. Afterwards run a normal workflow deploy (or `helm rollback`) to re-align.

## Stuck release (`another operation is in progress`, status `pending-upgrade`)

```bash
helm -n banking-dev history customer-api          # find last "deployed"/"superseded" revision
helm -n banking-dev rollback customer-api <REV>   # usually clears the pending state
```

## Verification checklist

- [ ] `helm status` shows `deployed`, revision = new rollback revision
- [ ] Running image tag equals the target revision's tag
- [ ] Smoke test passes; UI Service health is all UP
- [ ] Incident note: failed tag, reason, rollback time, follow-up ticket

## Important semantics

- `helm rollback` creates a **new** revision (append-only, auditable).
- Rollback restores Kubernetes manifests **and** ConfigMap values of that revision.
- It does **not** roll back data. Here H2 data is regenerated anyway; in production, database migrations must be backward compatible (expand/contract) so the application can roll back without the schema.
- Images stay in ECR (immutable), so any earlier tag can be redeployed by re-running that build's deployment or with `helm upgrade --set-string image.tag=<old-tag>`.
