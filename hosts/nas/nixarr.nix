{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.nixarr;

  allowedHosts = "nas.dvcorreia.loc,nas";

  # nixarr ships bazarr without any sandboxing
  sandbox = {
    CapabilityBoundingSet = "";
    LockPersonality = true;
    NoNewPrivileges = true;
    PrivateDevices = true;
    PrivateTmp = true;
    PrivateUsers = true;
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHome = true;
    ProtectHostname = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectProc = "invisible";
    ProtectSystem = "strict";
    RemoveIPC = true;
    RestrictAddressFamilies = [
      "AF_INET"
      "AF_INET6"
      "AF_NETLINK"
      "AF_UNIX"
    ];
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    SystemCallArchitectures = "native";
    SystemCallFilter = [
      "@system-service"
      "~@privileged"
    ];
  };
in
{
  imports = [ inputs.nixarr.nixosModules.default ];

  nixarr = {
    enable = true;
    mediaDir = "/mnt/storage/media";
    stateDir = "/var/lib/nixarr";

    # only jellyfin and seerr are open on the LAN, the admin UIs are reached over tailscale
    jellyfin = {
      enable = true;
      openFirewall = true;
    };

    sonarr = {
      enable = true;
      settings-sync.transmission.enable = true;
    };

    radarr = {
      enable = true;
      settings-sync.transmission.enable = true;
    };

    bazarr = {
      enable = true;
      settings-sync = {
        sonarr.enable = true;
        radarr.enable = true;
      };
    };

    prowlarr = {
      enable = true;
      settings-sync.enable-nixarr-apps = true;
    };

    seerr = {
      enable = true;
      openFirewall = true;
    };

    transmission = {
      enable = true;
      # let tailscale clients use the web UI
      extraAllowedIps = [ "100.64.*" ];
      extraSettings = {
        rpc-host-whitelist = "nas,nas.*";
        # the sandbox mounts .incomplete separately, moving out of it would copy every download
        incomplete-dir-enabled = false;
      };
    };
  };

  services.jellyfin.hardwareAcceleration = {
    enable = true;
    type = "vaapi";
    device = "/dev/dri/renderD128";
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      libva-vdpau-driver
      libvdpau-va-gl
    ];
  };

  # cloudflare bypass for indexers
  services.flaresolverr.enable = true;

  # no login from LAN, required for settings-sync API access
  services.sonarr.settings.auth.required = "DisabledForLocalAddresses";
  services.radarr.settings.auth.required = "DisabledForLocalAddresses";
  services.prowlarr.settings.auth.required = "DisabledForLocalAddresses";

  # hostnames the UIs answer to, loopback always works
  services.sonarr.settings.server.allowedHosts = allowedHosts;
  services.radarr.settings.server.allowedHosts = allowedHosts;
  services.prowlarr.settings.server.allowedHosts = allowedHosts;

  systemd.services = lib.mkMerge [
    # never fall back to the boot disk when the pool is missing
    (lib.genAttrs
      [
        "transmission"
        "sonarr"
        "radarr"
        "bazarr"
        "jellyfin"
      ]
      (_: {
        unitConfig.RequiresMountsFor = [ cfg.mediaDir ];
      })
    )
    {
      bazarr.serviceConfig = sandbox // {
        ReadWritePaths = [
          cfg.bazarr.stateDir
          "${cfg.mediaDir}/library"
        ];
      };

      # parses untrusted media, only needs to read it
      jellyfin.serviceConfig.ReadOnlyPaths = [ cfg.mediaDir ];
    }
  ];
}
