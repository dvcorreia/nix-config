{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.services.forgejo.settings) server;

  domain = "code.dvcorreia.com";
  tailnetIp = "100.64.0.5"; # `tailscale ip -4` on sines

  sshKeys = lib.getAttrs [
    "dvcorreia"
    "yubikey1-ed25519-sk"
    "work-laptop"
  ] inputs.self.sshKeys;
in
{
  imports = [ inputs.self.nixosModules.forgejo-kanidm ];

  services.forgejo.kanidm = {
    enable = true;
    users.diogo = sshKeys;
  };

  services.forgejo = {
    enable = true;
    lfs.enable = true;

    settings = {
      server = {
        DOMAIN = domain;
        ROOT_URL = "https://${domain}/";
        HTTP_ADDR = "127.0.0.1";
        # the ui is tailnet only, ssh is reachable on the public cgit domain
        SSH_DOMAIN = "git.dvcorreia.com";
      };

      # public repos are published on the internet by cgit
      repository.DEFAULT_PRIVATE = "private";
    };
  };

  services.headscale.settings.dns.extra_records = [
    {
      name = domain;
      type = "A";
      value = tailnetIp;
    }
  ];

  services.nginx.virtualHosts.${domain} = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://${server.HTTP_ADDR}:${toString server.HTTP_PORT}";
      proxyWebsockets = true;
      extraConfig = ''
        allow ${config.services.headscale.settings.prefixes.v4};
        deny all;

        client_max_body_size 512M;
      '';
    };
  };
}
