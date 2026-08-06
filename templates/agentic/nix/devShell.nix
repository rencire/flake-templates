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
  configured = inputs.confix.lib.configure {
    pkgs = pkgs';
    configDir = ./confix;
  };
in
{
  packages = [
    pkgs'.bun
    pkgs'.git
    pkgs'.entire
    configured.opencode
    # pkgs'.llm-agents.claude-code
    # pkgs'.llm-agents.codex
    # pkgs'.llm-agents.gemini-cli
  ];
  env.GSTACK_HOME = ".gstack";
  shellHook = pkgs'.lib.concatStringsSep "\n" (
    pkgs'.lib.mapAttrsToList
      (name: bundle: agentSkillsLib.mkShellHook {
        pkgs = pkgs';
        bundle = bundle pkgs';
        targets = { ${name} = agentBundle.targets.${name}; };
      })
      agentBundle.bundles
  );
}
