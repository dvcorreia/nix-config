{ config, pkgs, ... }:

{
  nixarr.jellyfin = {
    enable = true;
    openFirewall = true;
  };

  services.jellyfin = {
    # jellyfin rewrites encoding.xml on its own, without this the settings below are ignored
    forceEncodingConfig = true;

    hardwareAcceleration = {
      enable = true;
      type = "vaapi";
      device = "/dev/dri/renderD128";
    };

    transcoding = {
      enableHardwareEncoding = true;
      # what vainfo reports for the UHD 620
      hardwareDecodingCodecs = {
        h264 = true;
        hevc = true;
        hevc10bit = true;
        mpeg2 = true;
        vc1 = true;
        vp8 = true;
        vp9 = true;
      };
    };
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      intel-compute-runtime-legacy1 # opencl, for hdr tone mapping
      libva-vdpau-driver
      libvdpau-va-gl
    ];
  };

  # parses untrusted media, only needs to read it
  systemd.services.jellyfin.serviceConfig.ReadOnlyPaths = [ config.nixarr.mediaDir ];

  services.nginx.virtualHosts."jellyfin.nas.dvcorreia.com" = {
    useACMEHost = "nas.dvcorreia.com";
    forceSSL = true;
    extraConfig = ''
      client_max_body_size 20M;
      add_header X-Content-Type-Options "nosniff";
    '';
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString config.nixarr.jellyfin.port}";
      proxyWebsockets = true;
      extraConfig = "proxy_buffering off;";
    };
  };
}
