# Module: github-oidc

Lets GitHub Actions log in to ONE AWS account **without stored passwords or
keys**. Used by `projects/00-github-access` (run once per AWS account).

```
GitHub Actions run ──"I am repo X, env Y" (token signed by GitHub)──►
AWS OIDC provider checks the signature ──► 1-hour login for the matching role
```

## What it builds

| Resource | Why it exists |
|---|---|
| OIDC provider (0 or 1) | "This AWS account trusts tokens signed by GitHub." Only one per account, so `create_oidc_provider = false` reuses an existing one. |
| PLAN role + `ReadOnlyAccess` | Used on pull requests and `main`. Can look, cannot change. |
| PLAN role inline policy | Read the state notebook and write its lock file, only under `state_key_prefix`. |
| APPLY role + `AdministratorAccess` | Used only by jobs running in a GitHub Environment (`dev`, `prod`). Prod waits for a person to approve (set in GitHub). |
| Extra roles (0 or more) | Optional badges for other repos (Projects 2 and 3), from settings only. |

## Who may wear each role

| Role | Allowed GitHub "subject" (from the token) |
|---|---|
| plan | `repo:<owner/name>:pull_request`, `repo:<owner/name>:ref:refs/heads/main` |
| apply | `repo:<owner/name>:environment:dev`, `repo:<owner/name>:environment:prod` |
| extra | Whatever `subjects` you list in `additional_roles` |

Every role also requires the token's audience to be `sts.amazonaws.com`.

## Inputs

| Name | Default | Meaning |
|---|---|---|
| `name_prefix` | (required) | e.g. `retailco-github` |
| `create_oidc_provider` | `true` | `false` if the account already has the GitHub connection |
| `github_repository` | (required) | `owner/name` |
| `plan_branches` | `["main"]` | Branches allowed to use the plan role |
| `deployment_environments` | `["dev","prod"]` | GitHub Environments allowed to use the apply role |
| `state_bucket_name` | (required) | Terraform state bucket |
| `state_key_prefix` | (required) | e.g. `retailco/` |
| `plan_role_policy_arns` | `ReadOnlyAccess` | Plan role permissions |
| `apply_role_policy_arns` | `AdministratorAccess` | Apply role permissions |
| `additional_roles` | `{}` | Extra roles: `{ name = { subjects = [...], policy_arns = [...] } }` |
| `max_session_duration` | `3600` | Login lifetime in seconds |
| `tags` | `{}` | Extra labels |
| `github_repository_subject` | `null` | The repo as written in GitHub's ticket, if it includes ID numbers, e.g. `owner@123/name@456` |

## Outputs

| Name | Used by |
|---|---|
| `plan_role_arn` | GitHub variable `AWS_PLAN_ROLE_ARN` (step 11) |
| `apply_role_arn` | GitHub variable `AWS_APPLY_ROLE_ARN` (step 11) |
| `oidc_provider_arn` | Information |
| `additional_role_arns` | Projects 2 and 3 |

## Good to know

- Check whether the account already has the GitHub connection:
  `aws iam list-open-id-connect-providers` → if a line ends in `token.actions.githubusercontent.com`, set `create_oidc_provider = false`.
- `AdministratorAccess` on the apply role is acceptable for practice because only your repo, only inside GitHub Environments, and (for prod) only after approval can use it. Narrow it for real clients.
- These roles are **not** destroyed with dev: they live in their own project with their own state.