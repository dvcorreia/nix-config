{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.nixarr;

  # nixarr serves the qui webui on webuiPort; qBittorrent itself listens on qui.internalPort
  qbittorrentClient = {
    name = "qBittorrent";
    implementation = "QBittorrent";
    fields = {
      host = "localhost";
      port = config.nixarr.qbittorrent.qui.internalPort;
    };
  };

  # nixarr ships qui and bazarr without any sandboxing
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

  syncRetry = {
    after = [ "qbittorrent.service" ];
    wants = [ "qbittorrent.service" ];
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = 10;
    };
  };
in
{
  imports = [ inputs.nixarr.nixosModules.default ];

  nixarr = {
    enable = true;
    mediaDir = "/mnt/storage/media";
    stateDir = "/var/lib/nixarr";

    jellyfin = {
      enable = true;
      openFirewall = true;
    };

    sonarr = {
      enable = true;
      openFirewall = true;
      settings-sync.downloadClients = [ qbittorrentClient ];
    };

    radarr = {
      enable = true;
      openFirewall = true;
      settings-sync.downloadClients = [ qbittorrentClient ];
    };

    bazarr = {
      enable = true;
      openFirewall = true;
      settings-sync = {
        sonarr.enable = true;
        radarr.enable = true;
      };
    };

    prowlarr = {
      enable = true;
      openFirewall = true;
      settings-sync.enable-nixarr-apps = true;
    };

    seerr = {
      enable = true;
      openFirewall = true;
    };

    qbittorrent = {
      enable = true;
      openFirewall = true;
      webuiPort = 8080;
      # qui and the arrs reach it over loopback
      extraConfig.Preferences."WebUI\\Address" = "127.0.0.1";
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

  systemd.services = lib.mkMerge [
    # never fall back to the boot disk when the pool is missing
    (lib.genAttrs
      [
        "qbittorrent"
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
      # the only service talking to strangers: downloads only, library off limits
      qbittorrent.serviceConfig = {
        ReadOnlyPaths = [ cfg.mediaDir ];
        ReadWritePaths = [ "${cfg.mediaDir}/qbittorrent" ];
        # group writable, fs.protected_hardlinks only lets sonarr/radarr hardlink what they can write
        UMask = "0002";
      };

      qui.serviceConfig = sandbox // {
        ReadWritePaths = [ "${cfg.qbittorrent.stateDir}/qui" ];
      };

      bazarr.serviceConfig = sandbox // {
        ReadWritePaths = [
          cfg.bazarr.stateDir
          "${cfg.mediaDir}/library"
        ];
      };

      # parses untrusted media, only needs to read it
      jellyfin.serviceConfig.ReadOnlyPaths = [ cfg.mediaDir ];

      # the sync tests the download client, retry until qBittorrent is reachable
      sonarr-sync-config = syncRetry;
      radarr-sync-config = syncRetry;
    }
  ];
}
