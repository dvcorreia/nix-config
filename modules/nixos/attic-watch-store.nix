{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.attic-watch-store;
in
{
  options.services.attic-watch-store = {
    enable = lib.mkEnableOption "pushing new store paths to an attic binary cache";

    endpoint = lib.mkOption {
      type = lib.types.str;
      example = "https://cache.example.com";
      description = "Endpoint of the attic server.";
    };

    cache = lib.mkOption {
      type = lib.types.str;
      example = "homelab";
      description = "Name of the cache to push to, it has to exist already.";
    };

    tokenFile = lib.mkOption {
      type = lib.types.path;
      example = "/run/agenix/attic-watch-store-token";
      description = "File with an attic token that is allowed to push to the cache.";
    };
  };

  # follows https://github.com/Mic92/nixbot/blob/main/examples/attic-watch-store.nix
  config = lib.mkIf cfg.enable {
    systemd.services.attic-watch-store = {
      description = "Push new store paths to the attic binary cache";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      environment.HOME = "/var/lib/attic-watch-store";
      path = [ pkgs.attic-client ];

      serviceConfig = {
        DynamicUser = true;
        MemoryHigh = "5%";
        MemoryMax = "10%";
        LoadCredential = "token:${cfg.tokenFile}";
        StateDirectory = "attic-watch-store";
        Restart = "on-failure";
        RestartSec = 30;
      };

      # no xtrace, it would print the token to the journal
      script = ''
        set -eu -o pipefail
        attic login default ${cfg.endpoint} "$(< "$CREDENTIALS_DIRECTORY/token")"

        # exiting here marks the unit as failed and with it the activation that
        # started it, so wait for the server to be up and the cache to exist
        until attic cache info default:${cfg.cache} > /dev/null; do
          sleep 30
        done

        exec attic watch-store default:${cfg.cache}
      '';
    };
  };
}
