#!/usr/bin/env bash
# Run inside the dev shell. Use a private OpenCode database and disposable Git repo.
set -euo pipefail
init=$(command -v worktree-init) || { echo "missing worktree-init" >&2; exit 1; }
parent=$(readlink .agents/skills/rc-dev-loop)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state"
export OPENCODE_CONFIG="$tmp/empty.json" OPENCODE_TUI_CONFIG="$tmp/empty.json"
echo '{}' > "$OPENCODE_CONFIG"
unset OPENCODE_SESSION_ID OPENCODE_CONFIG_CONTENT
mkdir "$tmp/bin" "$tmp/test project"
export TEST_OPENCODE
TEST_OPENCODE=$(command -v opencode)
printf '%s\n' '#!/bin/sh' 'shift' 'exec "$TEST_OPENCODE" api --standalone "$@"' > "$tmp/bin/opencode"
chmod +x "$tmp/bin/opencode"
export PATH="$tmp/bin:$PATH"
cd "$tmp/test project"
git init -q
echo 'exit 1' > .envrc
echo 'throw "do not evaluate child flake"' > flake.nix
git add .envrc flake.nix
git -c user.name=Test -c user.email=test@example.org commit -qm init

"$init" --register-opencode
"$init" --register-opencode
id=$(opencode api get /api/project | jq -er '.[0].id')
child=$(opencode api post /api/worktree --data "{\"projectID\":\"$id\",\"name\":\"trial\"}" | jq -er .directory)
cd "$child"
test -f .agents/skills/rc-dev-loop/SKILL.md
test "$(readlink .agents/skills/rc-dev-loop)" = "$parent"
unlink .agents/skills/rc-dev-loop
ln -s /nix/store/00000000000000000000000000000000-agent-skills-bundle/rc-dev-loop .agents/skills/rc-dev-loop
ln -s "$tmp/custom" .agents/skills/custom
"$init"
test "$(readlink .agents/skills/custom)" = "$tmp/custom"
test "$(readlink .agents/skills/rc-dev-loop)" = "$parent"
"$init"
test "$(readlink .agents/skills/rc-dev-loop)" = "$parent"

mv .agents .agents.saved
mkdir "$tmp/outside"
ln -s "$tmp/outside" .agents
if "$init"; then exit 1; fi
test ! -e "$tmp/outside/skills"
cd "$tmp/test project"
opencode api patch "/api/project/$id" --data '{"commands":{"start":"true"}}' >/dev/null
if "$init" --register-opencode; then exit 1; fi
opencode api get /api/project | jq -e '.[0].commands.start == "true"'
