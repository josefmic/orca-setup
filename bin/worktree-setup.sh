#!/usr/bin/env bash
set -euo pipefail

repo=$(git worktree list --porcelain | sed -n '1s/^worktree //p')

(cd "$repo" && find . -type f \( -name '.env' -o -name '.env.*' \) \
  -not -path '*/node_modules/*' \
  -not -path '*/.git/*' \
  -not -path '*/.next/*' \
  -not -path '*/dist/*' \
  -print0 | tar --null -cf - -T -) | tar -xf -

if [[ -f pnpm-lock.yaml ]]; then
  install=(pnpm install --frozen-lockfile)
elif [[ -f package-lock.json ]]; then
  install=(npm ci)
else
  exit 0
fi

# Install detached so the setup tab closes at once and the agent chat is the first tab.
lock="$(git rev-parse --absolute-git-dir)/orca-setup-running"
touch "$lock"
nohup perl -MPOSIX -e 'setsid; exec @ARGV' bash -c 'trap "rm -f \"$0\"" EXIT; "$@"' "$lock" "${install[@]}" \
  >"${lock%-running}.log" 2>&1 </dev/null &
