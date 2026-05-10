# Branch protection policy (proposed)

Target branch: `main`

Suggested rules:

- Require status checks: `ci` must pass
- Require pull request reviews before merging (1 approving review)
- Dismiss stale reviews when new commits are pushed
- Enforce for administrators
- Require linear history (optional)

To apply automatically, run `scripts/apply_branch_protection.sh` with an admin token:

```bash
export GITHUB_ADMIN_TOKEN="<PAT_WITH_repo_and_admin_scopes>"
export GITHUB_REPOSITORY="<owner/repo>"
./scripts/apply_branch_protection.sh main
```
