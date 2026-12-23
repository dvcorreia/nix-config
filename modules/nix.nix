{ lib, pkgs, ... }:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  nix = lib.mkMerge [
    {
      package = pkgs.nixVersions.latest;

      settings = {
        experimental-features = [
          "cgroups"
          "dynamic-derivations"
          "flakes"
          "nix-command"
          "recursive-nix"
        ];

        trusted-users = [
          "root"
          "@wheel"
          "dvcorreia"
        ];

        substituters = [
          "https://nix-community.cachix.org"
          "http://proart-7950x.dvcorreia.loc:8080/nix-config" # reachable over tailscale
        ];

        trusted-public-keys = [
          "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
          "nix-config:GlBOQuU2bna9sPdyQM9BgcxOa+HD0576iK03FEy6Mao="
        ];

        # keep going when proart-7950x is off or tailscale is down
        connect-timeout = 5;
        fallback = true;

        warn-dirty = false;
      };
    }

    (lib.optionalAttrs (!isDarwin) {
      gc = {
        automatic = lib.mkDefault true;
        options = lib.mkDefault "--delete-older-than 14d";
        dates = lib.mkDefault "weekly";
      };
    })

    (lib.optionalAttrs isDarwin {
      settings = {
        # Causes annoying "cannot link ... to ...: File exists" errors on Darwin
        # see: https://github.com/NixOS/nix/issues/7273
        auto-optimise-store = lib.mkForce false;
      };

      gc = {
        automatic = true;
        options = "--delete-older-than 14d";
        interval = {
          Hour = 13;
          Minute = 00;
        };
      };
    })
  ];
}
