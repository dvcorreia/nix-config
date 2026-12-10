{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
{
  security.acme = {
    acceptTerms = true;
    defaults.email = "dv_correia@hotmail.com";
  };

  networking.firewall.allowedTCPPorts = [
    80
    443
  ];

  services.nginx = {
    enable = true;

    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;
    recommendedGzipSettings = true;

    # restore real client IPs from Cloudflare so anubis' X-Real-IP-bound
    # JWTs stay valid across Cloudflare's rotating egress IPs
    commonHttpConfig =
      let
        ranges = lib.concatMap (file: lib.splitString "\n" (lib.fileContents file)) [
          inputs.cloudflare-ips-v4
          inputs.cloudflare-ips-v6
        ];
      in
      lib.concatMapStringsSep "\n" (ip: "set_real_ip_from ${ip};") ranges
      + ''

        real_ip_header CF-Connecting-IP;
      '';
  };

  # set the group to acme and that anyone in the group can read the keys
  users.groups.acme = {
    members = [
      config.services.nginx.user
    ];
  };
}
