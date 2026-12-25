pkgs: {
  docs = pkgs.callPackage ./docs.nix { };
  onlook = pkgs.callPackage ./onlook.nix { };
}
