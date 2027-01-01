# nix/confix/opencode.nix
{
  lib,
  pkgs,
  skillBundle,
  ...
}:
{
  package = pkgs.llm-agents.opencode;
  # Keep the project environment on the server that executes tools.
  runShell = [
    ''
      private=true
      case "''${1-}" in serve|service|pair) private=false ;; esac
      for arg in "$@"; do
        case "$arg" in
          --server|--server=*|--standalone) private=false; break ;;
          --) break ;;
        esac
      done
      if $private; then set -- --standalone "$@"; fi
    ''
  ];
  settings = {
    "$schema" = "https://opencode.ai/config.json";
    skills = [ (toString skillBundle) ];
    # Agent rules follow the global allow; restrict exploration to local reads.
    agents.explore.permissions = [
      {
        action = "*";
        resource = "*";
        effect = "deny";
      }
    ]
    ++
      map
        (action: {
          inherit action;
          resource = "*";
          effect = "allow";
        })
        [
          "read"
          "glob"
          "grep"
        ];
    plugin = [
      "superpowers@git+https://github.com/obra/superpowers.git"
    ];
    permission = "allow";
    mcp = {
      nixos = {
        type = "local";
        enabled = true;
        command = [
          (lib.getExe pkgs.nix)
          "run"
          "github:utensils/mcp-nixos"
          "--"
        ];
      };
      # NOTE: This server still needs GITHUB_PERSONAL_ACCESS_TOKEN wired in
      # at runtime later, ideally via sops-nix or another secret manager.
      github = {
        type = "local";
        enabled = true;
        command = [
          (lib.getExe pkgs.github-mcp-server)
          "stdio"
        ];
        environment = {
          GITHUB_PERSONAL_ACCESS_TOKEN = "<set later>";
        };
      };
    };
  };
}
