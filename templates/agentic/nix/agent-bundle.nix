{ agentSkillsLib
, inputs
, lib
, sources
, skillSets
, targets
}:
let
  baseNameOf = path:
    let
      match = builtins.match ".*/([^/]+)" path;
    in
    if match == null then path else builtins.elemAt match 0;

  rewriteSkillName = { oldName, newName, text }:
    builtins.replaceStrings
      [ "name: ${oldName}" ]
      [ "name: ${newName}" ]
      text;

  finalNameFor = { prefix ? null, path }:
    let
      baseName = baseNameOf path;
    in
    if prefix == null then baseName else "${prefix}-${baseName}";

  mkSelectedSkill = { source, prefix ? null, path }:
    let
      baseName = baseNameOf path;
      finalName = finalNameFor { inherit prefix path; };
    in
    {
      name = finalName;
      value = {
        from = source;
        inherit path;
        rename = finalName;
        transform = { original, ... }:
          builtins.replaceStrings
            [ "~/.gstack/" ]
            [ "\${GSTACK_HOME:-\$HOME/.gstack}/" ]
            (rewriteSkillName {
              oldName = baseName;
              newName = finalName;
              text = original;
            });
      };
    };

  mkSkillSetEntries = setName:
    let
      cfg = skillSets.${setName} or (throw "agent-skills: unknown skill set '${setName}'");
      source = cfg.source or (throw "agent-skills: skill set '${setName}' requires a source");
      prefix = cfg.prefix or null;
    in
    if !(builtins.hasAttr source sources) then
      throw "agent-skills: skill set '${setName}' references unknown source '${source}'"
    else
      builtins.map
        (path: mkSelectedSkill { inherit source prefix path; })
        cfg.skills;

  duplicateNames = entries:
    let
      countName = counts: entry:
        let current = counts.${entry.name} or 0;
        in counts // { "${entry.name}" = current + 1; };
      counts = builtins.foldl' countName { } entries;
    in
    lib.attrNames (lib.filterAttrs (_: count: count > 1) counts);

  entriesToAttrs = targetName: entries:
    let
      duplicates = duplicateNames entries;
    in
    if duplicates != [ ] then
      throw "agent-skills: target '${targetName}' has duplicate skill names: ${builtins.concatStringsSep ", " duplicates}"
    else
      builtins.listToAttrs entries;

  mkSource = name: cfg:
    {
      subdir = cfg.subdir or ".";
      idPrefix = cfg.idPrefix or name;
    }
    // (if cfg ? input then { path = inputs.${cfg.input}; } else { path = cfg.path; })
    // (if cfg ? filter then { inherit (cfg) filter; } else { });

  sourceDefs = builtins.mapAttrs mkSource sources;

  catalog = agentSkillsLib.discoverCatalog sourceDefs;
  allowlist = agentSkillsLib.allowlistFor {
    sources = sourceDefs;
    inherit catalog;
    enable = [ ];
  };

  targetNames = lib.attrNames targets;

  mkTarget = targetName: cfg:
    if !(builtins.hasAttr targetName agentSkillsLib.defaultLocalTargets) then
      throw "agent-skills: unknown local target '${targetName}'"
    else
      agentSkillsLib.defaultLocalTargets.${targetName} // {
        enable = true;
        structure = "per-skill-link";
      };

  targetConfigs = builtins.mapAttrs mkTarget targets;

  explicitSkillsForTarget = targetName:
    let
      cfg = targets.${targetName};
      selectedSets = cfg.skillSets or [ ];
      entries = lib.concatMap mkSkillSetEntries selectedSets;
    in
    entriesToAttrs targetName entries;

  bundleFor = targetName: pkgs:
    agentSkillsLib.mkBundle {
      inherit pkgs;
      selection = agentSkillsLib.selectSkills {
        sources = sourceDefs;
        inherit catalog allowlist;
        skills = explicitSkillsForTarget targetName;
      };
    };
in
{
  bundles = builtins.listToAttrs (builtins.map
    (name: {
      inherit name;
      value = bundleFor name;
    })
    targetNames);
  targets = targetConfigs;
}
