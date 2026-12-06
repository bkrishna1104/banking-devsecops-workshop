#!/usr/bin/env python3
"""Lightweight hard-coded credential scan (complements Gitleaks, which runs in the pipeline).
Flags AWS keys, private keys, 12-digit AWS account IDs outside documentation placeholders,
tokens/passwords assigned literal values, and JWT-like strings."""
import os
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else '.'
SKIP_DIRS = {'node_modules', '.git', 'dist', 'coverage', 'target', 'reports', '.m2'}
SKIP_FILES = {'package-lock.json', 'scan_secrets.py'}
PATTERNS = {
    'AWS access key id': re.compile(r'\b(AKIA|ASIA)[0-9A-Z]{16}\b'),
    'AWS secret key assignment': re.compile(r'aws_secret_access_key\s*[=:]\s*[A-Za-z0-9/+]{40}', re.I),
    'Private key': re.compile(r'-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----'),
    'Password literal': re.compile(r'(password|passwd|secret|token)\s*[=:]\s*["\'][^"\'\s${}<>]{6,}["\']', re.I),
    'JWT': re.compile(r'\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}'),
    'AWS account id': re.compile(r'(?<![0-9])[0-9]{12}(?![0-9])'),
}
# Documented example values that are deliberately fake.
ALLOWED_ACCOUNT_IDS = {'123456789012', '111122223333'}
# AWS's own published documentation example credentials (never valid).
ALLOWED_LITERALS = ('AKIAIOSFODNN7EXAMPLE', 'wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY')

findings = []
for dirpath, dirnames, filenames in os.walk(ROOT):
    dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
    for name in filenames:
        if name in SKIP_FILES or name.endswith(('.png', '.jpg', '.zip', '.jar', '.svg')):
            continue
        path = os.path.join(dirpath, name)
        try:
            text = open(path, encoding='utf-8').read()
        except (UnicodeDecodeError, OSError):
            continue
        for lineno, line in enumerate(text.splitlines(), 1):
            if any(lit in line for lit in ALLOWED_LITERALS):
                continue
            for label, rx in PATTERNS.items():
                for m in rx.finditer(line):
                    if label == 'AWS account id':
                        if m.group(0) in ALLOWED_ACCOUNT_IDS:
                            continue
                        # ignore obvious non-account numbers: long digit runs inside IDs/timestamps
                        if re.search(r'(TXN|ACC|REF|sha|seed|SEED|e\+|[0-9]\.[0-9])', line):
                            continue
                    findings.append(f'{os.path.relpath(path, ROOT)}:{lineno}: {label}: {line.strip()[:120]}')

if findings:
    print('POSSIBLE HARD-CODED CREDENTIALS:')
    print('\n'.join(findings))
    sys.exit(1)
print('No hard-coded credentials, keys or AWS account IDs found.')
