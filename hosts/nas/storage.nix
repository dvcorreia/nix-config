{ lib, pkgs, ... }:

let
  disks = [ "disk1" ];
  mounts = map (label: "/mnt/${label}") disks;
in
{
  # provides mount.mergerfs
  system.fsPackages = [ pkgs.mergerfs ];

  fileSystems =
    lib.genAttrs mounts (mount: {
      label = baseNameOf mount;
      fsType = "ext4";
      options = [
        "noatime"
        "nofail"
      ];
    })
    // {
      "/mnt/storage" = {
        device = lib.concatStringsSep ":" mounts;
        fsType = "mergerfs";
        noCheck = true;
        depends = mounts;
        options = [
          "nofail"
          "cache.files=off"
          "category.create=pfrd"
          "func.getattr=newest"
          "dropcacheonclose=false"
          "minfreespace=200G"
          "branches-mount-timeout=30"
          "branches-mount-timeout-fail=true"
          "x-systemd.mount-timeout=45s"
          "fsname=mergerfs"
        ];
      };
    };
}
