#!/usr/bin/env python3
"""
Simple local agent runner that simulates the defined agents and performs deterministic actions
so the repository can progress without an external LLM. It writes a work log and can create a
branch with initial artifacts (TaskIntent model and docs) already committed.

Usage: python3 scripts/agent_runner.py
"""
import os
import subprocess
from datetime import datetime

LOG = 'work/agent_run.log'

def ensure_workdir():
    os.makedirs('work', exist_ok=True)

def log(msg):
    ensure_workdir()
    ts = datetime.utcnow().isoformat() + 'Z'
    with open(LOG, 'a') as f:
        f.write(f'[{ts}] {msg}\n')
    print(msg)

def run():
    log('Agent runner start')

    # Coordinator: create branch for initial dev
    branch = 'dev/initial-taskintent-docs'
    log(f'Coordinator: creating branch {branch}')
    subprocess.run(['git', 'checkout', '-b', branch], check=False)

    # Dev Lead / Feature Dev: ensure TaskIntent compiled (no-op) and commit
    log('Dev: ensure TaskIntent.swift present')
    if os.path.exists('Sources/VoiceBriefInsertionSpike/TaskIntent.swift'):
        subprocess.run(['git', 'add', 'Sources/VoiceBriefInsertionSpike/TaskIntent.swift'], check=False)
    if os.path.exists('docs/GETTING_STARTED.md'):
        subprocess.run(['git', 'add', 'docs/GETTING_STARTED.md'], check=False)

    subprocess.run(['git', 'commit', '-m', 'chore: add TaskIntent model and getting started docs from agent_runner'], check=False)

    # Push branch if remote exists
    log('Pushing branch to origin')
    subprocess.run(['git', 'push', '-u', 'origin', branch], check=False)

    # Technical Writer: update README link (idempotent)
    readme = 'README.md'
    if os.path.exists(readme):
        with open(readme, 'r') as f:
            content = f.read()
        if 'GETTING_STARTED.md' not in content:
            with open(readme, 'a') as f:
                f.write('\nSee docs/GETTING_STARTED.md for build and test instructions.\n')
            subprocess.run(['git', 'add', readme], check=False)
            subprocess.run(['git', 'commit', '-m', 'docs: link getting started in README'], check=False)
            subprocess.run(['git', 'push'], check=False)
            log('README updated with link to GETTING_STARTED.md')

    log('Agent runner finished')

if __name__ == '__main__':
    run()
