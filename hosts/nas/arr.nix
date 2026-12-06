{ ... }:

# arr stack: requests (seerr) -> sonarr/radarr -> prowlarr -> qbittorrent -> jellyfin
# everything runs as dvcorreia:users like jellyfin so /mnt/storage/media perms work
{
  services = {
    sonarr = {
      enable = true;
      user = "dvcorreia";
      group = "users";
      openFirewall = true;
      # LAN-only, no auth
      settings.auth.method = "none";
    };

    radarr = {
      enable = true;
      user = "dvcorreia";
      group = "users";
      openFirewall = true;
      # LAN-only, no auth
      settings.auth.method = "none";
    };

    # subtitles, hooks into sonarr/radarr
    bazarr = {
      enable = true;
      user = "dvcorreia";
      group = "users";
      openFirewall = true;
    };

    # indexer manager, syncs indexers into sonarr/radarr
    prowlarr = {
      enable = true;
      openFirewall = true;
      # LAN-only, no auth
      settings.auth.method = "none";
    };

    # captcha/cloudflare bypass for indexers
    flaresolverr.enable = true;

    # request UI for jellyfin users
    seerr = {
      enable = true;
      openFirewall = true;
    };
  };
}
