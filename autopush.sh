#!/bin/bash
set -e
COMMIT_MSG="${1:-update 5-node k8s terraform config}"
git add .
git status -s
if git diff --cached --quiet; then
  echo "No changes to commit."
  exit 0
fi
CURRENT_BRANCH=$(git branch --show-current)
git commit -m "$COMMIT_MSG"
git push -u origin "$CURRENT_BRANCH"
