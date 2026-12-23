{
  config,
  inputs,
  pkgs,
  ...
}:

let
  cfg = config.services.atticd;

  port = 8080;
  cache = "homelab";

  tailnetDomain =
    inputs.self.nixosConfigurations.sines.config.services.headscale.settings.dns.base_domain;
  localEndpoint = "127.0.0.1:${toString port}";
  tailnetEndpoint = "${config.networking.hostName}.${tailnetDomain}:${toString port}";

  serverConfig = (pkgs.formats.toml { }).generate "atticd.toml" cfg.settings;
in
{
  age.secrets.atticd-env.file = ../../secrets/atticd-env.age;

  # the port stays closed on the LAN, the cache is only reached over tailscale
  services.atticd = {
    enable = true;
    environmentFile = config.age.secrets.atticd-env.path;
    settings = {
      listen = "[::]:${toString port}";
      # api-endpoint is left unset on purpose: clients upload to it instead of
      # the endpoint they logged in to, which would tie local pushes to tailscale
      allowed-hosts = [
        localEndpoint
        tailnetEndpoint
      ];
      garbage-collection.default-retention-period = "3 months";
    };
  };

  # pushes the closure of everything built on this host (CI and remote builds),
  # skipping what cache.nixos.org already has
  systemd.services.attic-watch-store = {
    description = "Push new store paths to the attic binary cache";
    wantedBy = [ "multi-user.target" ];
    after = [ "atticd.service" ];
    requires = [ "atticd.service" ];

    path = [
      pkgs.attic-client
      cfg.package
    ];

    serviceConfig = {
      EnvironmentFile = cfg.environmentFile;
      DynamicUser = true;
      RuntimeDirectory = "attic-watch-store";
      Restart = "on-failure";
      RestartSec = 10;
    };

    script = ''
      export XDG_CONFIG_HOME=$RUNTIME_DIRECTORY

      # the token is minted from the server secret on every start, so there is
      # no client token to hand out or rotate
      token=$(atticadm -f ${serverConfig} make-token --sub watch-store --validity 10y \
        --pull ${cache} --push ${cache} --create-cache ${cache})
      unset ATTIC_SERVER_TOKEN_RS256_SECRET_BASE64

      attic login local http://${localEndpoint} "$token"
      attic cache info local:${cache} || attic cache create --public local:${cache}

      exec attic watch-store local:${cache}
    '';
  };
}
