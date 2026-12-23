{ config, ... }:
let
  domain = "pds.at.dvcorreia.com";
in
{
  age.secrets.bluesky-pds.file = ../../../secrets/bluesky-pds.age;

  services.bluesky-pds = {
    enable = true;
    pdsadmin.enable = true;
    environmentFiles = [ config.age.secrets.bluesky-pds.path ];
    settings = {
      PDS_HOSTNAME = domain;
      PDS_EMAIL_SMTP_URL = "smtp://localhost:25/?ignoreTLS=true";
      PDS_EMAIL_FROM_ADDRESS = "noreply@dvcorreia.com";
    };
  };

  services.nginx.virtualHosts.${domain} = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString config.services.bluesky-pds.settings.PDS_PORT}";
      proxyWebsockets = true;
      extraConfig = ''
        client_max_body_size 300M;
      '';
    };
  };
}
