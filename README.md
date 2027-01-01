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

In this repo and both agentic templates, start `opencode` from the trusted
dev shell. Each invocation starts a private server and loads `rc-*` skills
directly from the shell's Nix bundle. Worktrees need no registration.
If you registered the old `worktree-init` command, clear that startup command
in OpenCode project settings. Preserve unrelated custom commands.
Test with `nix develop -c bash nix/tests/opencode.sh` from the repository root.
From either agentic template run `nix develop -c bash ../../nix/tests/opencode.sh`.
The test checks the expected skill IDs and paths, then inspects model requests
with a loopback provider. Update the expected IDs when changing the selection.

Initialize a Rust project with the same agent tooling and a Rust development
environment using the `rust-agentic` template:

```
nix flake new -t github:rencire/flake-templates/main#rust-agentic my_rust_agentic_project
```

## Notes

- Most (if not all) templates leverage the
  [`flakelight`](https://github.com/nix-community/flakelight) framework.
- Each template is [`direnv`](https://github.com/direnv/direnv)-aware
