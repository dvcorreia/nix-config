{
  config,
  inputs,
  lib,
  ...
}:

let
  headscaleUrl = inputs.self.nixosConfigurations.sines.config.services.headscale.settings.server_url;
in
{
  age.identityPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  age.secrets.proart-tailscale-preauth-key.file = ../../secrets/proart-tailscale-preauth-key.age;

  services.tailscale = {
    enable = true;
    openFirewall = true;
    authKeyFile = config.age.secrets.proart-tailscale-preauth-key.path;
    useRoutingFeatures = "both";
    extraUpFlags = [
      "--login-server=${headscaleUrl}"
      "--accept-dns=true" # accept MagicDNS
      "--advertise-exit-node"
    ];
  };

  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  # enable udp gro forwarding for better tailscale exit node throughput
  # merged into the eno1 .link that wakeOnLan already generates
  systemd.network.links."40-eno1".linkConfig = lib.mkIf config.services.tailscale.enable {
    GenericReceiveOffloadUDPForwarding = true;
    GenericReceiveOffloadList = false;
  };
}
