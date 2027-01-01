#!/usr/bin/env bash
# Exercise the packaged CLI with an isolated database and no external services.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state"
unset OPENCODE_CONFIG_CONTENT OPENCODE_SESSION_ID OPENCODE_TUI_CONFIG
export OPENCODE_DISABLE_DEFAULT_PLUGINS=1 OPENCODE_DISABLE_AUTOUPDATE=1
config=$OPENCODE_CONFIG
test "$config" -ef "$(dirname "$(command -v opencode)")/../opencode-config.json"
bundle=$(jq -er '.skills[0]' "$config")
test -f "$bundle/rc-dev-loop/SKILL.md"
export OPENCODE_CONFIG="$tmp/test.json"
jq 'del(.plugin, .plugins, .mcp, .provider, .providers)' "$config" > "$OPENCODE_CONFIG"
mkdir "$tmp/test project"
cd "$tmp/test project"
git init -q
echo 'throw "do not evaluate child flake"' > flake.nix
git add flake.nix
git -c user.name=Test -c user.email=test@example.org commit -qm init
directory=$(jq -nr --arg dir "$PWD" '$dir|@uri')
id=$(opencode api get "/api/location?location%5Bdirectory%5D=$directory" | jq -er .project.id)
child=$(opencode api post /api/worktree --data "{\"projectID\":\"$id\",\"name\":\"trial\"}" | jq -er .directory)
cd "$child"
test ! -e .agents
test ! -e .claude
session=$(opencode api post /api/session --data "$(jq -nc --arg directory "$PWD" '{location:{directory:$directory}}')" | jq -er .data.id)
opencode api post "/api/experimental/session/$session/skill" --data '{"id":"rc-dev-loop","resume":false}'
opencode api get /api/config | jq -e --arg bundle "$bundle" '
  .[] | select(.info.skills == [$bundle]) |
  .info.agents.explore.permissions | any(.action=="skill" and .resource=="*" and .effect=="deny")'
