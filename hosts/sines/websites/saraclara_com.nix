{ config, ... }:
let
  domain = "saraclara.com";
  anubis = config.services.anubis.instances.${domain};
in
{
  services.anubis.instances.${domain}.settings.TARGET = "http://127.0.0.1:8382";

  services.nginx.virtualHosts.${domain} = {
    addSSL = true;
    enableACME = true;
    locations."/".proxyPass = "http://unix:${anubis.settings.BIND}";
  };

  services.nginx.virtualHosts."anubis-${domain}" = {
    serverName = domain;
    listen = [
      {
        addr = "127.0.0.1";
        port = 8382;
      }
    ];

    extraConfig = ''
      # log real client IPs forwarded by anubis
      set_real_ip_from 127.0.0.1;
      real_ip_header X-Real-IP;
    '';

    locations."/" = {
      return = ''200 '<img src="https://gifsec.com/wp-content/uploads/2022/09/middle-finger-gif-3.gif" />' '';
      extraConfig = ''
        default_type text/html;
      '';
    };
  };
}
