{
  config,
  inputs,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) system;
  domain = "dvcorreia.com";
  anubis = config.services.anubis.instances.${domain};
in
{
  services.anubis.instances.${domain}.settings.TARGET = "http://127.0.0.1:8380";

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
        port = 8380;
      }
    ];

    root = "${inputs.dvcorreia-website.packages.${system}.default}/share/dvcorreia-com";

    extraConfig = ''
      # avoid redirects leaking the internal port/scheme
      absolute_redirect off;
      # log real client IPs forwarded by anubis
      set_real_ip_from 127.0.0.1;
      real_ip_header X-Real-IP;
    '';

    locations."/" = {
      index = "index.html";
      tryFiles = "$uri $uri/ =404";
      extraConfig = ''
        error_page 404 /404.html;
      '';
    };
  };
}
