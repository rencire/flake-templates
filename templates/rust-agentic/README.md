# Notes

- OpenCode comes from the pinned `llm-agents` input (`pkgs.llm-agents.opencode`). Run
  `nix flake update llm-agents`, re-enter the shell, and restart OpenCode to update.
  Unfree packages are already enabled for other agent tools; OpenCode is MIT-licensed.
- Run `opencode` in the trusted dev shell. The TUI, `run`, `mini` and `api`
  default to a private server per invocation. Use `--server` to connect to
  an existing server. Each workspace may start its own local MCP processes.
- Run `opencode`, `pi` or `claude` from the parent shell in any worktree.
  OpenCode uses its default permissions and reads the Nix skill bundle
  through `settings.skills`. Pi uses `--skill` unless you pass `--no-skills`.
  Claude Code uses `--add-dir` with a Nix directory containing only a
  `.claude/skills` link to that bundle. No checkout links are installed.
- `selection.skillSets` in `nix/config/agent-skills-config.nix` defaults to
  `core`, `architecture` and `rust`. For APIs, workers and event consumers,
  add `"services"` to enable `rc-service-development` and its Twelve-Factor
  checklist. Other optional sets are `gui`, `dioxus` and `logging`
  (prompt conversation log) as needed. Use `selection.skills` for individual
  skills outside the selected sets. Re-enter the shell and restart the CLI.
- Run `nix run .#setup-entire` and `nix run .#setup-gstack` after generating
  this project to bootstrap your AI agent tooling. These are one-shot setup
  commands — commit the generated files after running them.

## Rust development

If direnv is installed and hooked into your shell, allow this repository once:

```bash
direnv allow
```

The committed `.envrc` uses nix-direnv's `use flake`, so the combined Rust and
agent development environment then loads automatically whenever you enter the
directory. Without direnv, enter it manually:

```bash
nix develop
```

Use the standard Cargo checks inside the shell:

```bash
cargo test
cargo fmt --check
cargo clippy --all-targets --all-features -- -D warnings
```

Build or run the application through Nix:

```bash
nix build
nix run
```

## `nix run .#setup-entire`

Writes `.entire/settings.json` from `nix/config/setup-entire-config.nix`, then
calls `entire enable -y` and `entire agent add` for each configured agent.

What it creates:

- `.entire/settings.json` — entire project config (checkpoint remote, telemetry)
- `.entire/.gitignore` — keeps session data out of version control
- Git hooks (`prepare-commit-msg`, `commit-msg`, `post-commit`, `pre-push`) —
  core session tracking that captures prompts, responses, and files touched
- Orphan branch `entire/checkpoints/v1` — session metadata that never pollutes
  your main branch
- Search subagents for Claude Code and Gemini — lets each agent query entire
  history
- Agent-specific config dirs (`.opencode/`, etc.)

Configure agents and checkpoint remote in `nix/config/setup-entire-config.nix`.

To disable: set `enable = false` in the config, then run the app again to call
`entire disable --project`.

## `nix run .#setup-gstack`

Copies gstack from the Nix store to `.gstack/repos/gstack`, then runs gstack's
`./setup` script for each configured host and agent.

What it creates:

- `.gstack/repos/gstack/` — local copy of the gstack repo with compiled binaries
  (browse, design, make-pdf, etc.)
- Symlinks to agent skill directories (`~/.claude/skills/gstack/`,
  `~/.config/opencode/skills/gstack/`) — one per host in `extraHosts`
- Skills prefixed with `gstack-*` for namespace clarity (e.g., `gstack-review`,
  `gstack-investigate`)
- Team enforcement hooks (`.claude/hooks/check-gstack.sh`) when
  `team.mode = "required"` — prevents Skill use without gstack installed
- Updates CLAUDE.md with a `## gstack (REQUIRED)` section

Configure hosts and team mode in `nix/config/setup-gstack-config.nix`.

Idempotent: safe to re-run. Only copies gstack from the Nix store if
`.gstack/repos/gstack/` doesn't already exist.
