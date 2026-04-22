#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPOS=(
  "pastef-elus-front"
  "pastef-elus-backend"
  "pastef-elus-infra-dev"
)

MESSAGE="${1:-}"
BRANCH_OVERRIDE="${2:-}"

if [[ -z "$MESSAGE" ]]; then
  echo "Usage: $0 \"commit message\" [branch]"
  exit 1
fi

for repo in "${REPOS[@]}"; do
  REPO_DIR="$ROOT_DIR/$repo"

  if [[ ! -d "$REPO_DIR/.git" ]]; then
    echo "Missing git repository: $repo"
    exit 1
  fi

  pushd "$REPO_DIR" >/dev/null

  CURRENT_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
  if [[ "$CURRENT_BRANCH" == "HEAD" ]]; then
    if git show-ref --verify --quiet refs/heads/main; then
      CURRENT_BRANCH="main"
    else
      CURRENT_BRANCH="master"
    fi
  fi

  TARGET_BRANCH="${BRANCH_OVERRIDE:-$CURRENT_BRANCH}"

  if [[ "$TARGET_BRANCH" == "master" ]] && ! git show-ref --verify --quiet refs/heads/master; then
    if git show-ref --verify --quiet refs/heads/main; then
      echo
      echo "Requested branch 'master' not found locally, using 'main' instead."
      TARGET_BRANCH="main"
    fi
  fi

  if ! git remote get-url origin >/dev/null 2>&1; then
    echo
    echo "Missing git remote 'origin' in $repo"
    echo "Add it first with:"
    echo "  cd \"$repo\" && git remote add origin <repo-url>"
    exit 1
  fi

  echo
  echo "==> $repo"
  echo "Branch: $TARGET_BRANCH"

  git add -A

  if git diff --cached --quiet; then
    echo "No local changes to commit."
  else
    git commit -m "$MESSAGE"
  fi

  git push origin "$TARGET_BRANCH"

  popd >/dev/null
done

echo
echo "All repositories processed."
