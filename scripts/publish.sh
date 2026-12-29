#!/bin/bash
# Replaces the results branch $BRANCH with what is in the folder $1.
COMMIT=$(git rev-parse HEAD); cd "$1" || exit 1
echo "$COMMIT" > commit.txt; rm -rf .git; git init -q -b "$BRANCH" && git add -A &&
  git -c user.name=bench -c user.email=bench@users.noreply.github.com commit -qm "Bench ${COMMIT:0:7}" && git push -qf "$REMOTE" "$BRANCH"
rm -rf .git
