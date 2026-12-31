{ pkgs, agentSkillsLib, agentBundle }:
let
  roots = { agents = ".agents"; claude = ".claude"; };
  directories = map (name: roots.${name}) (builtins.attrNames agentBundle.targets);
  installSkills = pkgs.lib.concatStringsSep "\n" (
    pkgs.lib.mapAttrsToList (
      name: bundle:
      agentSkillsLib.mkShellHook {
        inherit pkgs;
        bundle = bundle pkgs;
        targets.${name} = agentBundle.targets.${name};
      }
    ) agentBundle.bundles
  );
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

    # Never follow a checkout's symlinks into another workspace.
    roots=(${builtins.concatStringsSep " " directories})
    for root in "''${roots[@]}"; do
      if [[ -L "$root" || -L "$root/skills" ]]; then
        echo "Refusing to install through symlink: $root/skills" >&2
        exit 1
      fi
      # After GC the upstream installer cannot resolve its old links with readlink -f.
      for link in "$root"/skills/*; do
        [[ -L "$link" && ! -e "$link" ]] || continue
        old=$(readlink "$link")
        if [[ "$old" =~ ^/nix/store/[a-z0-9]{32}-agent-skills-bundle/([^/]+)$ &&
              "''${BASH_REMATCH[1]}" == "''${link##*/}" ]]; then
          unlink "$link"
        fi
      done
    done
    unset AGENT_SKILLS_ROOT AGENT_SKILLS_FORCE AGENT_SKILLS_LOCAL_DESTS
    ${installSkills}
  '';
}
