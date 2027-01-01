let
  rcSkill = path: {
    source = "rencire";
    inherit path;
    prefix = "rc";
  };
in
{
  sources = {
    rencire = {
      input = "rencire-skills";
      subdir = "skills";
    };
  };

  skills = {
    rc-application-gui = rcSkill "application-gui";
    rc-design-doc = rcSkill "design-doc";
    rc-dev-loop = rcSkill "dev-loop";
    rc-dioxus-ui = rcSkill "dioxus-ui";
    rc-doc-table-of-contents = rcSkill "doc-table-of-contents";
    rc-domain-driven-design = rcSkill "domain-driven-design";
    rc-nix-repo = rcSkill "nix-repo";
    rc-prompt-conversation-log = rcSkill "prompt-conversation-log";
    rc-public-repo-readiness = rcSkill "public-repo-readiness";
    rc-rust = rcSkill "rust";
    rc-service-development = rcSkill "service-development";
    rc-software-architecture = rcSkill "software-architecture";
    rc-system-architecture = rcSkill "system-architecture";
    rc-vcs = rcSkill "vcs";
  };

  skillSets.core = [
    "rc-dev-loop"
    "rc-doc-table-of-contents"
    "rc-nix-repo"
    "rc-public-repo-readiness"
    "rc-vcs"
  ];
  skillSets.architecture = [
    "rc-design-doc"
    "rc-domain-driven-design"
    "rc-software-architecture"
    "rc-system-architecture"
  ];
  skillSets.rust = [ "rc-rust" ];
  skillSets.services = [ "rc-service-development" ];
  skillSets.gui = [ "rc-application-gui" ];
  skillSets.dioxus = [ "rc-dioxus-ui" ];
  skillSets.logging = [ "rc-prompt-conversation-log" ];

  selection = {
    skillSets = [
      "core"
      "architecture"
      "rust"
    ];
    skills = [ ];
  };
}
