# pre-commit-hooks

## no-push-to-branch

Prevent accidental pushes to `main`. The hook checks the remote destination,
so it also catches `git push origin HEAD:main` from a feature branch.

### Setup

Use [prek](https://prek.j178.dev/) or [pre-commit](https://pre-commit.com/)
4.4 or later with a POSIX shell.
Add this entry to the `repos` list in `.pre-commit-config.yaml`.

```yaml
repos:
  - repo: https://github.com/hhk7734/pre-commit-hooks
    rev: v0.1.1
    hooks:
      - id: no-push-to-branch
```

Install the hook in each clone.

```sh
prek install --hook-type pre-push
```

For pre-commit, use `pre-commit install --hook-type pre-push` instead.

If you already run other hooks on commit, you can set
`default_install_hook_types: [pre-commit, pre-push]` and
`default_stages: [pre-commit]` at the top of the config and run
`prek install`. This hook explicitly selects the `pre-push` stage.

### Protect other branches

Each `--branch` takes an exact branch name. Supplying any names replaces the
default list, so include `main` if you want to keep protecting it.

```yaml
- id: no-push-to-branch
  args: [--branch, main, --branch, release/stable]
```

### Limits

This is a local safeguard. It works only in clones with the hook installed
and can be skipped with `git push --no-verify`.

The hook checks [`PRE_COMMIT_REMOTE_BRANCH`](https://pre-commit.com/#pre-push).
[pre-commit](https://github.com/pre-commit/pre-commit/blob/v4.7.0/pre_commit/commands/hook_impl.py)
passes at most one destination per push and skips branch deletions.
Push one branch at a time. Use server-side rules when you need enforcement.

## Development

From the repository root, install both Git hooks and run the checks on a
feature branch.

```sh
prek install
prek validate-config .pre-commit-config.yaml
prek validate-manifest .pre-commit-hooks.yaml
prek run --all-files
tests/test-no-push-to-branch.sh
```

The integration test installs the hook from the working tree into a temporary
repository and pushes to a local bare repository. It uses prek by default.
Run `tests/test-no-push-to-branch.sh pre-commit` to test with pre-commit.

GitHub Actions checks the configuration and runs the integration test with
both tools on pull requests and pushes to `main`.
