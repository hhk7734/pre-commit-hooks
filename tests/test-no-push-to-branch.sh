#!/bin/sh
# Run from the repository root with prek or pre-commit on PATH.
set -eu
runner=${1:-prek}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PREK_HOME="$tmp/prek" PRE_COMMIT_HOME="$tmp/cache" GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"

# Test the working tree as a hook repository without publishing it.
git init -q -b main "$tmp/hooks"
cp -R .pre-commit-hooks.yaml src "$tmp/hooks/"
git -C "$tmp/hooks" add .pre-commit-hooks.yaml src/no-push-to-branch
git -C "$tmp/hooks" commit -qm hooks
git init -q --bare "$tmp/origin.git"
git init -q -b main "$tmp/client"
cd "$tmp/client"
git remote add origin "$tmp/origin.git"

cat >.pre-commit-config.yaml <<EOF
repos:
  - repo: "$tmp/hooks"
    rev: $(git -C "$tmp/hooks" rev-parse HEAD)
    hooks:
      - id: no-push-to-branch
EOF
git add .pre-commit-config.yaml
git commit -qm initial
git push -q origin main
"$runner" install --hook-type pre-push

expect_blocked() {
    if git push origin "$1" >"$tmp/output" 2>&1; then
        echo "Unexpectedly pushed $1" >&2
        exit 1
    fi
    grep -F "Direct push to '$2' blocked" "$tmp/output"
}

git commit --allow-empty -qm update
expect_blocked main main
git switch -qc feature
git push -q origin feature
expect_blocked HEAD:main main

echo '        args: [--branch, develop, --branch, release/stable]' >>.pre-commit-config.yaml
git add .pre-commit-config.yaml
git commit -qm 'Change protected branches'
expect_blocked HEAD:refs/heads/develop develop
expect_blocked HEAD:refs/heads/release/stable release/stable
git push -q origin HEAD:refs/tags/release/stable
git push -q origin HEAD:main
