{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  domain = "headscale.dvcorreia.com";
  tailnetDomain = "dvcorreia.loc";

  client = config.services.kanidm.provision.systems.oauth2.headscale;

  inherit (inputs.self.nixosConfigurations) nas;
  nasTailnetIp = "100.64.0.12"; # `tailscale ip -4` on nas

  extra_records =
    let
      record = name: {
        name = "${name}.nas.dvcorreia.com";
        type = "A";
        value = nasTailnetIp;
      };
      arrServices = [
        "bazarr"
        "prowlarr"
        "radarr"
        "seerr"
        "sonarr"
        "transmission"
      ];
    in
    lib.optionals nas.config.services.jellyfin.enable [ (record "jellyfin") ]
    ++ map record (lib.filter (name: nas.config.nixarr.${name}.enable) arrServices);
in
{
  services.kanidm.provision.systems.oauth2.headscale = {
    displayName = "Headscale";
    originUrl = "https://${domain}/oidc/callback";
    originLanding = "https://${domain}";
    basicSecretFile = "/var/lib/kanidm-oauth2/headscale";
    preferShortUsername = true;
    scopeMaps.idm_all_persons = [
      "openid"
      "profile"
      "email"
    ];
  };

  systemd.services.headscale = {
    wants = [ "kanidm.service" ];
    after = [ "kanidm.service" ];
    serviceConfig.LoadCredential = "oidc-client-secret:${client.basicSecretFile}";
  };

  environment.systemPackages = with pkgs; [ headscale ];

  services.headscale = {
    enable = true;
    address = "127.0.0.1"; # default
    port = 8080; # default

    settings = {
      server_url = "https://${domain}";
      dns = {
        magic_dns = true;
        override_local_dns = true;
        base_domain = tailnetDomain;
        search_domains = [ tailnetDomain ];
        inherit extra_records;
        nameservers.global = [
          "1.1.1.1"
          "1.0.0.1"
          "2606:4700:4700::1111"
          "2606:4700:4700::1001"
        ];
      };
      oidc = {
        issuer = "${config.services.kanidm.server.settings.origin}/oauth2/openid/headscale";
        client_id = "headscale";
        client_secret_path = "/run/credentials/headscale.service/oidc-client-secret";
        pkce.enabled = true;
        allowed_users = [
          "dv_correia@hotmail.com"
          "sarasantosclara@gmail.com"
        ];
      };
      policy.path = ./policies.jsonc;
    };
  };

  users.groups.${config.services.headscale.group}.members = [
    "nginx"
    "dvcorreia"
  ];

  services.nginx.virtualHosts.${domain} = {
    addSSL = true;
    enableACME = true;
    locations."/" = {
      proxyPass = "http://localhost:${toString config.services.headscale.port}";
      proxyWebsockets = true;
    };
  };
}
