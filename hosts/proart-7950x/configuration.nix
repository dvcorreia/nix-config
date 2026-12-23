{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    # ./work.nix  # disabled: troubleshooting kernel panics with virtualbox modules
    ./github-runners.nix
    ./attic.nix
    ./tailscale.nix
    ./prometheus.nix
    ./nut.nix
    ../../modules/nix.nix
    inputs.agenix.nixosModules.default
    inputs.disko.nixosModules.disko
  ];

  nix.gc = {
    automatic = true;
    options = "--delete-older-than 90d";
  };
  nix.settings = {
    min-free = 20 * 1024 * 1024 * 1024; # 20 GiB
    max-free = 50 * 1024 * 1024 * 1024; # 50 GiB
  };

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  networking = {
    hostName = "proart-7950x";
    networkmanager.enable = true;
  };

  networking = {
    interfaces.eno1.wakeOnLan.enable = true;
    firewall.allowedUDPPorts = [ 9 ];
  };

  nixpkgs = {
    overlays = [
      inputs.self.overlays.unstable-packages
    ];
    hostPlatform = "x86_64-linux";
  };

  environment.systemPackages = with pkgs; [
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

  time.timeZone = "Europe/Lisbon";

  console.keyMap = "pt-latin1";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    supportedLocales = [
      "C.UTF-8/UTF-8"
      "en_US.UTF-8/UTF-8"
      "pt_PT.UTF-8/UTF-8"
    ];
    extraLocaleSettings = {
      LC_MEASUREMENT = "pt_PT.UTF-8";
      LC_MONETARY = "pt_PT.UTF-8";
      LC_TIME = "pt_PT.UTF-8";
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

  system.stateVersion = "25.11";
}
