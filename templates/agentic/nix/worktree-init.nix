{ pkgs, agentBundle }:
let
  targets = pkgs.lib.mapAttrsToList (name: target: {
    inherit (target) dest;
    bundle = toString (agentBundle.bundles.${name} pkgs);
  }) agentBundle.targets;
in
pkgs.writeShellApplication {
  name = "worktree-init";
  runtimeInputs = [ pkgs.coreutils pkgs.jq ];
  text = ''
    if [[ $# == 1 && $1 == --register-opencode ]]; then
      [[ -e .git ]] || { echo "Run at the trusted Git checkout root" >&2; exit 1; }
      directory=$(jq -nr --arg dir "$(pwd -P)" '$dir | @uri')
      project=$(opencode api get "/api/location?location%5Bdirectory%5D=$directory" |
        jq -er '.project.id')
      current=$(opencode api get /api/project |
        jq -er --arg id "$project" '.[] | select(.id == $id) | .commands.start // ""')
      # The server starts a login shell, which can discard the dev shell PATH.
      init=$(realpath "$0")
      if [[ -n "$current" && ! "$current" =~ ^/nix/store/[a-z0-9]{32}-worktree-init/bin/worktree-init$ ]]; then
        echo "Existing OpenCode startup command left unchanged" >&2
        exit 1
      fi
      if [[ "$current" != "$init" ]]; then
        opencode api patch "/api/project/$project" \
          --data "$(jq -nc --arg start "$init" '{commands:{start:$start}}')" |
          jq -e --arg start "$init" '.commands.start == $start' >/dev/null
      fi
      echo "OpenCode project $project uses $init"
      exit 0
    fi
    [[ $# == 0 ]] || { echo "Usage: worktree-init [--register-opencode]" >&2; exit 2; }

    exec ${pkgs.python3}/bin/python3 -I ${./sync-skills.py} \
      ${pkgs.lib.escapeShellArg (builtins.toJSON targets)}
  '';
}
