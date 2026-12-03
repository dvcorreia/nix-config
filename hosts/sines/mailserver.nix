{ inputs, config, ... }:
{
  imports = [
    inputs.nixos-mailserver.nixosModules.default
  ];

  age.secrets.mailserver-dvcorreia-password = {
    file = ../../secrets/mailserver-dvcorreia-password.age;
    owner = config.mailserver.storage.owner;
    group = config.mailserver.storage.group;
  };

  mailserver = {
    enable = true;
    stateVersion = 5;
    fqdn = "mail.dvcorreia.com";
    domains = [ "dvcorreia.com" ];
    systemContact = "postmaster@dvcorreia.com";

    x509.useACMEHost = config.mailserver.fqdn;

    listeners.submission.enable = true;

    fullTextSearch = {
      enable = true;
      autoIndex = true;
      fallback = false;
    };
    indexDir = "/var/lib/dovecot/indices";

    dmarcReporting.enable = true;

    srs = {
      enable = true;
      domain = "srs.dvcorreia.com";
    };

    accounts = {
      "diogo@dvcorreia.com" = {
        hashedPasswordFile = config.age.secrets.mailserver-dvcorreia-password.path;
        aliases = [
          "postmaster@dvcorreia.com"
          "me@dvcorreia.com"
        ];
      };
    };
  };

  # mailserver needs a local dnssec-validating resolver
  services.knot-resolver = {
    enable = true;

    # bypasses tailscale MagicDNS, so forward tailnet names to tailscale
    settings.forward = [
      {
        subtree = config.services.headscale.settings.dns.base_domain;
        servers = [ "100.100.100.100" ];
        options.dnssec = false;
      }
    ];
  };

  services.nginx.virtualHosts.${config.mailserver.fqdn} = {
    enableACME = true;
    forceSSL = true;
  };
}
