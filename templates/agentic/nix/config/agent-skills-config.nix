{
  sources = {
    rencire = {
      input = "rencire-skills";
      subdir = "skills";
    };
  };

  skillSets = {
    rc = {
      source = "rencire";
      prefix = "rc";
      skills = [
        "dev-loop"
        "doc-table-of-contents"
        "nix-repo"
        "public-repo-readiness"
        "vcs"
      ];
    };

  };

  targets = {
    agents.skillSets = [ "rc" ];
  };
}
