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
    rc-dev-loop = rcSkill "dev-loop";
    rc-doc-table-of-contents = rcSkill "doc-table-of-contents";
    rc-nix-repo = rcSkill "nix-repo";
    rc-public-repo-readiness = rcSkill "public-repo-readiness";
    rc-vcs = rcSkill "vcs";
  };

  skillSets.rc = [
    "rc-dev-loop"
    "rc-doc-table-of-contents"
    "rc-nix-repo"
    "rc-public-repo-readiness"
    "rc-vcs"
  ];

  targets = {
    agents = {
      skillSets = [ "rc" ];
      skills = [ ];
    };
  };
}
