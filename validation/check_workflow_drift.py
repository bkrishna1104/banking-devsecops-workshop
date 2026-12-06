#!/usr/bin/env python3
"""Guards against drift between the four standalone GitHub Actions workflows.

Rules:
  1. All ci-cd.yml files have the same jobs and the same ordered step names.
  2. The three Java ci-cd.yml files are identical once service-specific values are normalised.
  3. The frontend's deploy and notify jobs, and every build-job step from "08 Secret scan" on,
     equal the Java versions (only Trivy skip-dirs and the BUILD_NUMBER build-arg may differ).
  4. All rollback.yml files are identical once normalised.
Run: python3 validation/check_workflow_drift.py [project-root]
"""
import os
import re
import sys

import yaml

ROOT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..')
APPS = {'customer-api': ('banking-customer-api', '8081', 'Customer API'),
        'account-api': ('banking-account-api', '8082', 'Account API'),
        'transaction-api': ('banking-transaction-api', '8083', 'Transaction API'),
        'frontend': ('banking-frontend', '8080', 'Banking Frontend')}


def load(app, name):
    repo, port, title = APPS[app]
    text = open(os.path.join(ROOT, repo, '.github', 'workflows', name)).read()
    text = text[text.index('name:'):]                     # header comments may differ
    text = text.replace(repo, '<REPO>').replace(app, '<APP>').replace(title, '<TITLE>').replace(f"'{port}'", "'<PORT>'")
    return text, yaml.safe_load(text)


def step_names(doc, job):
    return [re.sub(r'Set up (Java 21|Node\.js 22)', 'Set up toolchain', s.get('name', s.get('uses', '')))
            for s in doc['jobs'][job]['steps']]


def strip_variance(obj):
    """Remove the two documented frontend differences, then serialise for comparison."""
    def walk(o):
        if isinstance(o, dict):
            return {k: ('<SKIP>' if k == 'skip-dirs' else walk(v)) for k, v in o.items()}
        if isinstance(o, list):
            return [walk(v) for v in o]
        if isinstance(o, str):
            return o.replace('  --build-arg BUILD_NUMBER="${GITHUB_RUN_NUMBER}" \\\n', '')
        return o
    return yaml.safe_dump(walk(obj), sort_keys=True)


def main():
    errors = []
    ci = {app: load(app, 'ci-cd.yml') for app in APPS}
    rb = {app: load(app, 'rollback.yml')[0] for app in APPS}
    ref_text, ref = ci['customer-api']
    for app, (text, doc) in ci.items():
        if list(doc['jobs']) != list(ref['jobs']):
            errors.append(f'{app}: job list differs {list(doc["jobs"])}')
            continue
        for job in ref['jobs']:
            if step_names(doc, job) != step_names(ref, job):
                errors.append(f'{app}: steps of job {job} differ')
    for app in ('account-api', 'transaction-api'):
        if ci[app][0] != ref_text:
            errors.append(f'{app}: ci-cd.yml differs from customer-api after normalisation')
    fe = ci['frontend'][1]
    for job in ('deploy', 'notify'):
        if strip_variance(fe['jobs'][job]) != strip_variance(ref['jobs'][job]):
            errors.append(f'frontend: job {job} differs from the Java workflows')
    tail = lambda d: [s for s in d['jobs']['build-and-scan']['steps']][
        [s.get('name') for s in d['jobs']['build-and-scan']['steps']].index('08 Secret scan (Gitleaks)'):]
    if strip_variance(tail(fe)) != strip_variance(tail(ref)):
        errors.append('frontend: security scan / image steps differ from the Java workflows')
    for app, text in rb.items():
        if text != rb['customer-api']:
            errors.append(f'{app}: rollback.yml differs after normalisation')

    print(f"jobs: {', '.join(ref['jobs'])}; build-and-scan steps: {len(ref['jobs']['build-and-scan']['steps'])}, "
          f"deploy steps: {len(ref['jobs']['deploy']['steps'])}")
    if errors:
        print('WORKFLOW DRIFT DETECTED:\n' + '\n'.join(errors))
        sys.exit(1)
    print('No drift: Java workflows identical; frontend shares all gates, deploy, rollback and notification steps.')


if __name__ == '__main__':
    main()
