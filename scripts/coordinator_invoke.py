#!/usr/bin/env python3
import os
import sys
import json
import urllib.request
import urllib.parse

GITHUB_API = "https://api.github.com"

def gh_api(path, method='GET', data=None, token=None, headers=None):
    url = GITHUB_API + path
    req = urllib.request.Request(url, method=method)
    req.add_header('Accept', 'application/vnd.github+json')
    if token:
        req.add_header('Authorization', f'token {token}')
    if headers:
        for k,v in headers.items():
            req.add_header(k,v)
    if data is not None:
        body = json.dumps(data).encode('utf-8')
        req.add_header('Content-Type', 'application/json')
        req.data = body
    try:
        with urllib.request.urlopen(req) as resp:
            return json.load(resp)
    except urllib.error.HTTPError as e:
        print('GitHub API error:', e.read().decode(), file=sys.stderr)
        raise

def get_issue(repo, issue_number, token):
    return gh_api(f'/repos/{repo}/issues/{issue_number}', token=token)

def post_comment(repo, issue_number, body, token):
    return gh_api(f'/repos/{repo}/issues/{issue_number}/comments', method='POST', data={'body': body}, token=token)

def add_assignees(repo, issue_number, assignees, token):
    return gh_api(f'/repos/{repo}/issues/{issue_number}/assignees', method='POST', data={'assignees': assignees}, token=token)

def add_labels(repo, issue_number, labels, token):
    return gh_api(f'/repos/{repo}/issues/{issue_number}/labels', method='POST', data={'labels': labels}, token=token)

def call_agent_api(agent_url, api_key, prompt):
    if not agent_url:
        return None
    headers = {'Content-Type': 'application/json'}
    if api_key:
        headers['Authorization'] = f'Bearer {api_key}'
    req = urllib.request.Request(agent_url, data=json.dumps({'prompt': prompt}).encode('utf-8'), headers=headers, method='POST')
    try:
        with urllib.request.urlopen(req) as resp:
            return json.load(resp)
    except Exception as e:
        print('Agent API call failed:', e, file=sys.stderr)
        return None

def main():
    repo = os.environ.get('GITHUB_REPOSITORY')
    issue_number = os.environ.get('ISSUE_NUMBER')
    token = os.environ.get('GITHUB_TOKEN')
    agent_url = os.environ.get('AGENT_API_URL')
    agent_key = os.environ.get('AGENT_API_KEY')

    if not repo or not issue_number or not token:
        print('Missing required environment variables', file=sys.stderr)
        sys.exit(1)

    issue = get_issue(repo, issue_number, token)
    title = issue.get('title')
    body = issue.get('body') or ''

    prompt = (
        f"You are the Coordinator agent. Given the issue title and body, suggest an owner (GitHub username), priority label (high/medium/low), and any required artifacts.\n"
        f"Issue title: {title}\nIssue body:\n{body}\n\nRespond as JSON: { '{"owner":"","priority":"","artifacts":[],"comment":""}' }"
    )

    agent_resp = call_agent_api(agent_url, agent_key, prompt)

    if agent_resp and isinstance(agent_resp, dict):
        owner = agent_resp.get('owner')
        priority = agent_resp.get('priority')
        artifacts = agent_resp.get('artifacts', [])
        comment = agent_resp.get('comment', '')
    else:
        # fallback simple heuristic
        owner = issue.get('user', {}).get('login')
        priority = 'medium'
        artifacts = []
        comment = 'Fallback: assigned back to issue author; set priority to medium.'

    labels = []
    if priority:
        labels.append(f'ready-for-dev' if priority in ['high','medium'] else 'low-priority')
    labels.append('in-progress')

    if owner:
        try:
            add_assignees(repo, issue_number, [owner], token)
        except Exception:
            print(f'Could not assign {owner}; skipping assignment', file=sys.stderr)

    try:
        add_labels(repo, issue_number, labels, token)
    except Exception:
        print('Could not add labels', file=sys.stderr)

    handoff = {
        'issue': int(issue_number),
        'owner': owner,
        'priority': priority,
        'artifacts': artifacts,
    }

    comment_body = f"Coordinator handoff:\n```json\n{json.dumps(handoff, indent=2)}\n```\n{comment}"
    post_comment(repo, issue_number, comment_body, token)

    print('Coordinator completed for issue', issue_number)

if __name__ == '__main__':
    main()
