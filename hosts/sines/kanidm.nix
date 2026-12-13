{
  config,
  lib,
  pkgs,
  ...
}:
let
  domain = "id.dvcorreia.com";
  cert = config.security.acme.certs.${domain};

  clientSecretFiles = lib.filter (file: file != null) (
    lib.mapAttrsToList (
      _: client: client.basicSecretFile
    ) config.services.kanidm.provision.systems.oauth2
  );
in
{
  services.kanidm = {
    package = pkgs.kanidmWithSecretProvisioning_1_12;

    server = {
      enable = true;
      settings = {
        inherit domain;
        origin = "https://${domain}";
        tls_chain = "${cert.directory}/fullchain.pem";
        tls_key = "${cert.directory}/key.pem";
        http_client_address_info.x-forward-for = [ "127.0.0.1" ];
        online_backup.versions = 7;
      };
    };

    client = {
      enable = true;
      settings.uri = config.services.kanidm.server.settings.origin;
    };

    provision = {
      enable = true;

      persons = {
        dvcorreia = {
          displayName = "Diogo Correia";
          mailAddresses = [ "dv_correia@hotmail.com" ];
        };
        sara = {
          displayName = "Sara";
          mailAddresses = [ "sarasantosclara@gmail.com" ];
        };
      };
    };
  };

  # kanidm only serves https, so it shares the nginx certificate
  security.acme.certs.${domain} = {
    group = config.users.groups.kanidm.name;
    reloadServices = [ "kanidm.service" ];
  };

  users.groups.kanidm.members = [ config.services.nginx.user ];

  systemd.services.kanidm = {
    wants = [ "acme-${domain}.service" ];
    after = [ "acme-${domain}.service" ];
  };

  # oauth2 client secrets are generated on the host and handed to both kanidm
  # and the client, so they never have to be managed by hand
  systemd.services.kanidm-oauth2-secrets = {
    description = "Generate kanidm OAuth2 client secrets";
    requiredBy = [ "kanidm.service" ];
    before = [ "kanidm.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      User = "kanidm";
      StateDirectory = "kanidm-oauth2";
      StateDirectoryMode = "0700";
      UMask = "0077";
    };
    script = lib.concatMapStrings (file: ''
      [ -s ${file} ] || ${lib.getExe pkgs.openssl} rand -hex 32 > ${file}
    '') clientSecretFiles;
  };

  services.nginx.virtualHosts.${domain} = {
    forceSSL = true;
    enableACME = true;
    locations."/".proxyPass = "https://${config.services.kanidm.server.settings.bindaddress}";
  };
}
