{ inputs, inputs', pkgs, ... }:
let
  agentSkillsLib = inputs."agent-skills".lib."agent-skills";
  agentSkillsConfig = import ./config/agent-skills-config.nix;
  agentBundle = import ./agent-bundle.nix {
    inherit agentSkillsLib inputs;
    lib = pkgs.lib;
    inherit (agentSkillsConfig) sources skills skillSets targets;
  };
  pkgs' = (pkgs.extend inputs."llm-agents".overlays.shared-nixpkgs).extend (
    _: prev: {
      entire = inputs'."entire-cli-flake".packages.default;
    }
  );
  worktreeInit = import ./worktree-init.nix {
    pkgs = pkgs';
    inherit agentBundle;
  };
  configured = inputs.confix.lib.configure {
    pkgs = pkgs';
    configDir = ./confix;
  };
  rustToolchain =
    with inputs.fenix.packages.${pkgs.system};
    combine [
      complete.cargo
      complete.clippy
      complete.rust-src
      complete.rustc
      complete.rustfmt
    ];
in
{
  packages = [
    pkgs'.bun
    pkgs'.git
    pkgs'.coreutils
    pkgs'.jq
    pkgs'.entire
    configured.opencode
    worktreeInit
    rustToolchain
    pkgs'.rust-analyzer-nightly
    # pkgs'.llm-agents.claude-code
    # pkgs'.llm-agents.codex
    # pkgs'.llm-agents.gemini-cli
  ];
  env.GSTACK_HOME = ".gstack";
  shellHook = "${worktreeInit}/bin/worktree-init";
}
