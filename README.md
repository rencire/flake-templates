# Flake Templates

## About

This is my personal collection of flake templates.

## Usage

Examples:

Initialize new flake project folder with "minimal" template:

```
nix flake new -t github:rencire/flake-templates/main#minimal my_project
```

Add flake template to existing project folder:

```
cd my_project
nix flake init -t github:rencire/flake-templates/main#minimal
```

Initialize new flake project folder with the agent-enabled "agentic" template:

```
nix flake new -t github:rencire/flake-templates/main#agentic my_agentic_project
```

Then bootstrap Entire in the generated project:

```
cd my_agentic_project
nix develop
nix run .#setup-entire
```

This writes Entire and agent config into the repo, such as `.entire/` and
`.opencode/`, which should then be committed in the generated project.

In this repo and both agentic templates, start `opencode`, `pi`, or `claude`
from the trusted dev shell. All three read one `rc-*` skill bundle from the
Nix store. OpenCode defaults to a private server. Worktrees need no
registration or separate shell activation.

The root and `agentic` select `core` and `architecture` (9 skills).
`rust-agentic` adds `rust` (10 skills). All three catalogs also offer
`services`, `gui`, `dioxus` and `logging` as independent opt-ins.
For APIs, workers and event consumers, add `"services"` to `selection.skillSets`
in `nix/config/agent-skills-config.nix`. This enables `rc-service-development`
and its Twelve-Factor checklist.

If you registered the old `worktree-init` command, clear that startup command
in OpenCode project settings. Preserve unrelated custom commands.
Test with `nix develop -c bash nix/tests/opencode.sh` from the repository root.
From either agentic template run `nix develop -c bash ../../nix/tests/opencode.sh`.
The test checks skill discovery across all three CLIs and inspects OpenCode
tool access with a loopback provider. Update the expected IDs when changing
`selection` in `nix/config/agent-skills-config.nix`. For a project with the
`services` set enabled, pass `--services` to the test script to also check
discovery of the skill and the presence of its checklist.

Initialize a Rust project with the same agent tooling and a Rust development
environment using the `rust-agentic` template:

```
nix flake new -t github:rencire/flake-templates/main#rust-agentic my_rust_agentic_project
```

## Notes

- Most (if not all) templates leverage the
  [`flakelight`](https://github.com/nix-community/flakelight) framework.
- Each template is [`direnv`](https://github.com/direnv/direnv)-aware
