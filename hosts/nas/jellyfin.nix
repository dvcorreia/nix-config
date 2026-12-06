{ pkgs, ... }:

{
  services.jellyfin = {
    enable = true;
    user = "dvcorreia";
    group = "users";
    openFirewall = true;

    hardwareAcceleration = {
      enable = true;
      type = "vaapi";
      device = "/dev/dri/renderD128";
    };
  };

  systemd.tmpfiles.rules = [
    "d /mnt/storage/media 0775 dvcorreia users -"
  ];

  # media pool is owned by dvcorreia:users (see README)
  users.users.dvcorreia.extraGroups = [
    "video"
    "render"
  ];

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver # iHD, Broadwell (2014) and newer
      libva-vdpau-driver
      libvdpau-va-gl
    ];
  };
}
