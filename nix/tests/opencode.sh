#!/usr/bin/env bash
# Exercise the packaged CLI with an isolated database and no external services.
set -euo pipefail
tests=$(cd "$(dirname "$0")" && pwd)
expected=(rc-dev-loop rc-doc-table-of-contents rc-nix-repo rc-public-repo-readiness rc-vcs
  rc-design-doc rc-domain-driven-design rc-software-architecture rc-system-architecture)
if [[ -f Cargo.toml ]]; then
  expected+=(rc-rust)
fi
if [[ ${1-} == --services ]]; then
  expected+=(rc-service-development)
fi
for link in .agents/skills/rc-*; do
  if [[ -L "$link" && $(readlink "$link") == /nix/store/*-agent-skills-bundle/"${link##*/}" ]]; then
    echo "Obsolete skill link: $link" >&2
    exit 1
  fi
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state"
unset OPENCODE_CONFIG_CONTENT OPENCODE_SESSION_ID OPENCODE_TUI_CONFIG
export OPENCODE_DISABLE_DEFAULT_PLUGINS=1 OPENCODE_DISABLE_AUTOUPDATE=1
config=$OPENCODE_CONFIG
jq -e 'has("permission") == false and (.plugin | index("opencode-worktree") == null)' "$config" >/dev/null
test "$config" -ef "$(dirname "$(command -v opencode)")/../opencode-config.json"
bundle=$(jq -er '.skills[0]' "$config")
test -f "$bundle/rc-dev-loop/SKILL.md"
if [[ ${1-} == --services ]]; then
  test -s "$bundle/rc-service-development/references/twelve-factor.md"
fi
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
bun "$tests/opencode.mjs" "$bundle" "${expected[@]}"

# Check the other wrapped commands in the same isolated child worktree.
for cli in pi claude; do
  command -v "$cli" >/dev/null || { echo "Missing $cli in the dev shell" >&2; exit 1; }
done
export PI_CODING_AGENT_DIR="$HOME/.pi/agent" CLAUDE_CONFIG_DIR="$HOME/.claude"
export ANTHROPIC_BASE_URL=http://127.0.0.1:1 ANTHROPIC_AUTH_TOKEN=test
pi list --help | grep '^  pi list \[' >/dev/null
claude auth --help | grep 'Usage: claude auth' >/dev/null
pi_commands() {
  echo '{"type":"get_commands"}' |
    timeout 30 pi --no-extensions --no-session --mode rpc "$@" |
    jq -er 'select(.command=="get_commands" and .success) | [.data.commands[] |
      select(.source=="skill") | .name | ltrimstr("skill:")] | sort'
}
pi_commands --no-skills | jq -e 'length==0' >/dev/null
pi_commands | jq -r '.[]' > "$tmp/pi"
echo '{"type":"control_request","request_id":"test","request":{"subtype":"initialize"}}' |
  timeout 30 claude --bare -p --verbose --input-format stream-json --output-format stream-json |
  jq -er 'select(.type=="control_response") | .response.response.commands[].name' > "$tmp/claude"
for cli in pi claude; do
  for skill in "$bundle"/*; do
    grep -Fxq "${skill##*/}" "$tmp/$cli" || { echo "$cli missing ${skill##*/}" >&2; exit 1; }
  done
done
test ! -e .agents/skills
test ! -e .claude/skills
echo "Pi and Claude Code discovered all bundled skills"
