{
  config,
  inputs,
  pkgs,
  ...
}:

let
  port = 8080;
  cache = "nix-config";

  tailnetDomain =
    inputs.self.nixosConfigurations.sines.config.services.headscale.settings.dns.base_domain;
  localEndpoint = "127.0.0.1:${toString port}";
  tailnetEndpoint = "${config.networking.hostName}.${tailnetDomain}:${toString port}";
in
{
  imports = [ inputs.self.nixosModules.attic-watch-store ];

  age.secrets.atticd-env.file = ../../secrets/atticd-env.age;
  age.secrets.attic-watch-store-token.file = ../../secrets/attic-watch-store-token.age;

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
  services.attic-watch-store = {
    enable = true;
    endpoint = "http://${localEndpoint}";
    inherit cache;
    tokenFile = config.age.secrets.attic-watch-store-token.path;
  };

  systemd.services.attic-watch-store = {
    after = [ "atticd.service" ];
    wants = [ "atticd.service" ];
  };

  environment.systemPackages = [ pkgs.attic-client ];
}
