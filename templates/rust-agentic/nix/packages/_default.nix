{
  inputs,
  pkgs,
  src,
  ...
}:
let
  rustToolchain =
    with inputs.fenix.packages.${pkgs.system};
    combine [
      minimal.cargo
      minimal.rustc
    ];
  craneLib = (inputs.crane.mkLib pkgs).overrideToolchain rustToolchain;
  cargoSrc = craneLib.cleanCargoSource src;
  cargoArtifacts = craneLib.buildDepsOnly {
    src = cargoSrc;
    pname = "my-rust-app-deps";
    version = "0.1.0";
  };
in
craneLib.buildPackage {
  inherit cargoArtifacts;
  src = cargoSrc;
  pname = "my-rust-app";
  version = "0.1.0";
}
