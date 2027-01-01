{ pkgs, skillBundle, ... }:
{
  # Pi stores settings in the writable user profile. Keep project skills
  # scoped to this invocation and leave management commands in first position.
  package = pkgs.writeShellScriptBin "pi" ''
    useSkills=true
    case "''${1-}" in
      install|remove|uninstall|update|list|config|auth|mcp) useSkills=false ;;
    esac
    for arg in "$@"; do
      case "$arg" in
        --no-skills|-ns) useSkills=false; break ;;
        --) break ;;
      esac
    done
    if $useSkills; then set -- --skill ${skillBundle} "$@"; fi
    exec ${pkgs.pi-coding-agent}/bin/pi "$@"
  '';
}
