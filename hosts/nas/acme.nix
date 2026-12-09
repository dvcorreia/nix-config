{ config, ... }:
let
  domain = "nas.dvcorreia.com";
in
{
  age.secrets.cloudflare-dns-token.file = ../../secrets/cloudflare-dns-token.age;

  security.acme = {
    acceptTerms = true;
    defaults.email = "dv_correia@hotmail.com";

    # nas is not reachable from the internet, so ownership is proven over DNS
    certs.${domain} = {
      domain = "*.${domain}";
      dnsProvider = "cloudflare";
      credentialFiles.CF_DNS_API_TOKEN_FILE = config.age.secrets.cloudflare-dns-token.path;
    };
  };

  # 80 and 443 stay closed on the LAN, vhosts are only reached over tailscale
  services.nginx = {
    enable = true;

    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    recommendedGzipSettings = true;
  };

  users.groups.acme.members = [ config.services.nginx.user ];
}
