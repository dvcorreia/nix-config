{
  config,
  inputs,
  pkgs,
  ...
}:

let
  # nixarr serves the qui webui on webuiPort; qBittorrent itself listens on qui.internalPort
  qbittorrentClient = {
    name = "qBittorrent";
    implementation = "QBittorrent";
    fields = {
      host = "localhost";
      port = config.nixarr.qbittorrent.qui.internalPort;
    };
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

  # the sync tests the download client, retry until qBittorrent is reachable
  systemd.services = {
    sonarr-sync-config = syncRetry;
    radarr-sync-config = syncRetry;
  };
}
