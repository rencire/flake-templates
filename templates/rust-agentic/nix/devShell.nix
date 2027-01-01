{
  inputs,
  inputs',
  pkgs,
  ...
}:
let
  pkgs' = (pkgs.extend inputs."llm-agents".overlays.shared-nixpkgs).extend (
    _: prev: {
      entire = inputs'."entire-cli-flake".packages.default;
    }
  );
  configured = inputs.confix.lib.configure {
    pkgs = pkgs';
    configDir = ./confix;
    extraArgs.skillBundle = import ./agent-bundle.nix {
      inherit inputs;
      pkgs = pkgs';
    };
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
    rustToolchain
    pkgs'.rust-analyzer-nightly
    configured.pi
    configured.claude-code
  ];
  env.GSTACK_HOME = ".gstack";
  env.OPENCODE_CONFIG = "${configured.opencode}/opencode-config.json";
}
