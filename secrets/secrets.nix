let
  keys = import ./ssh-keys.nix;
  inherit (keys) dvcorreia;
in
{
  "cloudflare-dns-token.age".publicKeys = [
    dvcorreia
    keys.nas
  ];
  "hetzner-homelab-api-token.age".publicKeys = [ dvcorreia ];
  "opentofu-encryption-key.age".publicKeys = [ dvcorreia ];
  "proart-tailscale-preauth-key.age".publicKeys = [
    dvcorreia
    keys.proart-7950x
  ];
  "sines-tailscale-preauth-key.age".publicKeys = [
    dvcorreia
    keys.sines
  ];
  "rpi3b-home-tailscale-preauth-key.age".publicKeys = [
    dvcorreia
    keys.rpi3b-home
  ];
  "rpi3b-home-wifi.age".publicKeys = [
    dvcorreia
    keys.rpi3b-home
  ];
  "nas-tailscale-preauth-key.age".publicKeys = [
    dvcorreia
    keys.nas
  ];
  "ups-passwd.age".publicKeys = [
    dvcorreia
    keys.proart-7950x
  ];

  "bluesky-pds.age".publicKeys = [
    dvcorreia
    keys.sines
  ];
  "grafana-secret-key.age".publicKeys = [
    dvcorreia
    keys.sines
  ];
  "mailserver-dvcorreia-password.age".publicKeys = [
    dvcorreia
    keys.sines
  ];
  "gh-actions-runner-dvcorreia-nix-config.age".publicKeys = [
    dvcorreia
    keys.proart-7950x
  ];
  "atticd-env.age".publicKeys = [
    dvcorreia
    keys.proart-7950x
  ];
  "attic-watch-store-token.age".publicKeys = [
    dvcorreia
    keys.proart-7950x
  ];

}
