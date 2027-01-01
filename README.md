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

This repo and both agentic templates install `rc-*` skills on `nix develop`.
Run `worktree-init --register-opencode` from a trusted project root inside
its dev shell to provision the same skills in new OpenCode worktrees.
Repeat after changing the approved skill bundle or collecting its store path.
Test in an isolated project with `nix develop -c bash nix/tests/worktree-init.sh`
from the template repository root.

Concurrent initializers serialize per checkout. Only same-name links into
Nix skill bundles are managed. If a local skill conflicts with a selected
skill, move it aside and rerun `worktree-init`.

Initialize a Rust project with the same agent tooling and a Rust development
environment using the `rust-agentic` template:

```
nix flake new -t github:rencire/flake-templates/main#rust-agentic my_rust_agentic_project
```

## Notes

- Most (if not all) templates leverage the
  [`flakelight`](https://github.com/nix-community/flakelight) framework.
- Each template is [`direnv`](https://github.com/direnv/direnv)-aware
