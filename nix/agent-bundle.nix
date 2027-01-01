{
  inputs,
  pkgs,
  config ? import ./config/agent-skills-config.nix,
}:
let
  inherit (pkgs) lib;
  inherit (config)
    sources
    skills
    skillSets
    selection
    ;
  agentSkillsLib = inputs.agent-skills.lib.agent-skills;

  sourceDefs = lib.mapAttrs (
    name: cfg:
    {
      path = if cfg ? input then inputs.${cfg.input} else cfg.path;
      subdir = cfg.subdir or ".";
      idPrefix = cfg.idPrefix or name;
    }
    // lib.optionalAttrs (cfg ? filter) { inherit (cfg) filter; }
  ) sources;

  expand =
    name:
    let
      members = skillSets.${name} or (throw "agent-skills: unknown skill set '${name}'");
    in
    if builtins.isList members then
      members
    else
      throw "agent-skills: skill set '${name}' must be a list";
  names = lib.concatMap expand (selection.skillSets or [ ]) ++ (selection.skills or [ ]);
  duplicates = lib.attrNames (
    lib.filterAttrs (_: group: builtins.length group > 1) (builtins.groupBy lib.id names)
  );

  select =
    name:
    let
      cfg = skills.${name} or (throw "agent-skills: unknown skill '${name}'");
      source = cfg.source or (throw "agent-skills: skill '${name}' requires a source");
      path = cfg.path or (throw "agent-skills: skill '${name}' requires a path");
      baseName = builtins.baseNameOf path;
      expected = if (cfg.prefix or null) == null then baseName else "${cfg.prefix}-${baseName}";
    in
    if !(builtins.hasAttr source sources) then
      throw "agent-skills: skill '${name}' references unknown source '${source}'"
    else if name != expected then
      throw "agent-skills: skill '${name}' must be named '${expected}'"
    else
      {
        from = source;
        inherit path;
        rename = name;
        transform =
          { original, ... }:
          builtins.replaceStrings
            [ "name: ${baseName}" "~/.gstack/" ]
            [ "name: ${name}" "\${GSTACK_HOME:-$HOME/.gstack}/" ]
            # The pinned system-architecture description has an unquoted
            # YAML colon. Pi skips the skill until upstream fixes it.
            (
              if name == "rc-system-architecture" then
                builtins.replaceStrings
                  [ "structural decisions: choosing" ]
                  [ "structural decisions including choosing" ]
                  original
              else
                original
            );
      };

  catalog = agentSkillsLib.discoverCatalog sourceDefs;
  allowlist = agentSkillsLib.allowlistFor {
    sources = sourceDefs;
    inherit catalog;
    enable = [ ];
  };
in
if duplicates != [ ] then
  throw "agent-skills: duplicate skill names: ${builtins.concatStringsSep ", " duplicates}"
else
  agentSkillsLib.mkBundle {
    inherit pkgs;
    selection = agentSkillsLib.selectSkills {
      sources = sourceDefs;
      inherit catalog allowlist;
      skills = lib.genAttrs names select;
    };
  }
