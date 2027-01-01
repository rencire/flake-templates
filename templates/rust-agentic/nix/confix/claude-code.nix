{ pkgs, skillBundle, ... }:
let
  # Claude discovers .claude/skills under each additional directory.
  skillRoot = pkgs.runCommand "claude-skill-root" { } ''
    mkdir -p "$out/.claude"
    ln -s ${skillBundle} "$out/.claude/skills"
  '';
in
{
  package = pkgs.llm-agents.claude-code;
  flags."--add-dir" = toString skillRoot;
}
