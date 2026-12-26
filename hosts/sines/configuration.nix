{
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./anubis.nix
    ./disko.nix
    ./acme.nix
    ./mailserver.nix
    ./websites
    ./git
    ./kanidm.nix
    ./prometheus.nix
    ./grafana.nix
    ./miniflux.nix
    ./atproto/pds.nix
    ./headscale
    ../../modules/nix.nix
    inputs.agenix.nixosModules.default
    inputs.disko.nixosModules.disko
  ];

  boot.loader.grub.enable = true;

  networking.hostName = "sines";

  # Hetzner Cloud has no IPv6 autoconfiguration
  # https://github.com/nix-community/srvos/issues/586
  networking.interfaces.enp1s0.ipv6.addresses = [
    {
      address = "2a01:4f9:c013:bba::1";
      prefixLength = 64;
    }
  ];

  networking.defaultGateway6 = {
    address = "fe80::1";
    interface = "enp1s0";
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    gnumake
    git
    ghostty # for the 'xterm-ghostty': unknown terminal type
  ];

  users.users =
    let
      inherit (inputs.self) sshKeys;
    in
    {
      root.openssh.authorizedKeys.keys = with sshKeys; [
        dvcorreia
        yubikey1-ed25519-sk
        work-laptop
      ];

      dvcorreia = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];

        openssh.authorizedKeys.keys = with sshKeys; [
          dvcorreia
          yubikey1-ed25519-sk
          work-laptop
        ];
      };
    };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  system.stateVersion = "24.11";
}
