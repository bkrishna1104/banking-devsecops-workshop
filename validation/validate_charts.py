#!/usr/bin/env python3
"""Render every chart in several scenarios with the offline renderer and validate the resulting
Kubernetes manifests against the official OpenAPI schemas (kubernetes-validate)."""
import copy
import json
import os
import subprocess
import sys

import yaml
import kubernetes_validate

ROOT = os.environ.get('PROJECT_ROOT', os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
RENDER = os.environ.get('HELMRENDER_BIN', '/tmp/helmrender-bin')
K8S_VERSION = '1.31.0'
CHARTS = {
    'customer-api': 'banking-customer-api/helm/customer-api',
    'account-api': 'banking-account-api/helm/account-api',
    'transaction-api': 'banking-transaction-api/helm/transaction-api',
    'frontend': 'banking-frontend/helm/frontend',
}
IMAGE = {'image': {'repository': '123456789012.dkr.ecr.ap-south-1.amazonaws.com/banking/{app}',
                   'tag': '1.0.0-42-a1b2c3d'},
         'build': {'number': '42', 'gitCommit': 'a1b2c3d'}}
ALL_OPTIONAL = {'autoscaling': {'enabled': True}, 'podDisruptionBudget': {'enabled': True},
                'networkPolicy': {'enabled': True}, 'replicaCount': 2}


def merge(a, b):
    out = copy.deepcopy(a)
    for k, v in b.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = merge(out[k], v)
        else:
            out[k] = copy.deepcopy(v)
    return out


def render(chart_dir, values, release='rel', ns='banking-dev'):
    path = '/tmp/values.json'
    json.dump(values, open(path, 'w'))
    return subprocess.run([RENDER, chart_dir, path, release, ns], capture_output=True, text=True)


def main():
    failures = 0
    out_dir = '/tmp/rendered'
    os.makedirs(out_dir, exist_ok=True)
    for app, rel in CHARTS.items():
        chart = os.path.join(ROOT, rel)
        base = yaml.safe_load(open(f'{chart}/values.yaml'))
        dev = yaml.safe_load(open(f'{chart}/values-dev.yaml'))
        image = json.loads(json.dumps(IMAGE).replace('{app}', app))
        scenarios = {
            'dev': merge(merge(base, dev), image),
            'all-optional': merge(merge(merge(base, dev), image), ALL_OPTIONAL),
        }
        for name, values in scenarios.items():
            r = render(chart, values, release=app)
            if r.returncode != 0:
                print(f'FAIL {app}/{name}: render error\n{r.stderr}')
                failures += 1
                continue
            open(f'{out_dir}/{app}-{name}.yaml', 'w').write(r.stdout)
            docs = [d for d in yaml.safe_load_all(r.stdout) if d]
            kinds = []
            for d in docs:
                kinds.append(d['kind'])
                try:
                    kubernetes_validate.validate(d, K8S_VERSION, strict=True)
                except Exception as e:  # noqa: BLE001
                    print(f'FAIL {app}/{name}: {d["kind"]}/{d["metadata"]["name"]}: {str(e)[:400]}')
                    failures += 1
            # semantic checks
            dep = next(d for d in docs if d['kind'] == 'Deployment')
            svc = next(d for d in docs if d['kind'] == 'Service')
            c = dep['spec']['template']['spec']['containers'][0]
            assert svc['metadata']['name'] == app, f'service name must be {app}'
            assert svc['spec']['type'] == 'ClusterIP'
            assert c['image'] == f"{image['image']['repository']}:{image['image']['tag']}"
            assert c['securityContext']['readOnlyRootFilesystem'] is True
            assert c['securityContext']['runAsNonRoot'] is True
            assert dep['spec']['selector']['matchLabels'].items() <= dep['spec']['template']['metadata']['labels'].items()
            assert svc['spec']['selector'].items() <= dep['spec']['template']['metadata']['labels'].items()
            cm = next(d for d in docs if d['kind'] == 'ConfigMap')
            assert all('{{' not in str(v) for v in cm['data'].values()), 'unrendered tpl in ConfigMap'
            if name == 'all-optional':
                assert {'HorizontalPodAutoscaler', 'PodDisruptionBudget', 'NetworkPolicy'} <= set(kinds), kinds
                assert 'replicas' not in dep['spec'], 'replicas must be omitted when HPA enabled'
            else:
                assert not {'HorizontalPodAutoscaler', 'PodDisruptionBudget', 'NetworkPolicy'} & set(kinds)
            print(f'PASS {app}/{name}: {", ".join(sorted(kinds))}')

        # negative test: image.repository missing must fail with the `required` message
        r = render(chart, merge(base, dev), release=app)
        if r.returncode == 0 or 'image.repository is required' not in r.stderr:
            print(f'FAIL {app}/missing-image: expected required() failure, got rc={r.returncode} {r.stderr[:200]}')
            failures += 1
        else:
            print(f'PASS {app}/missing-image: required() guard triggered')

    print('\nRESULT:', 'ALL CHART CHECKS PASSED' if failures == 0 else f'{failures} FAILURE(S)')
    sys.exit(1 if failures else 0)


if __name__ == '__main__':
    main()
