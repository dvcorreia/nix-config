{ lib, pkgs, ... }:

let
  disks = [ "disk1" ];
  mounts = map (label: "/mnt/${label}") disks;

  # data only, nothing stored on the pool should ever run
  dataOnly = [
    "nosuid"
    "nodev"
    "noexec"
  ];
in
{
  # provides mount.mergerfs
  system.fsPackages = [ pkgs.mergerfs ];

  # tmpfiles refuses to manage dirs below a pool root owned by a regular user
  systemd.tmpfiles.rules = [ "d /mnt/storage 0755 root root -" ];

  fileSystems =
    lib.genAttrs mounts (mount: {
      label = baseNameOf mount;
      fsType = "ext4";
      options = [
        "noatime"
        "nofail"
      ]
      ++ dataOnly;
    })
    // {
      "/mnt/storage" = {
        device = lib.concatStringsSep ":" mounts;
        fsType = "mergerfs";
        noCheck = true;
        depends = mounts;
        options = [
          "nofail"
          # nofail drops the ordering, tmpfiles must still run after the pool is mounted
          "x-systemd.before=local-fs.target"
          "cache.files=off"
          "category.create=pfrd"
          "func.getattr=newest"
          "dropcacheonclose=false"
          "minfreespace=200G"
          "branches-mount-timeout=30"
          "branches-mount-timeout-fail=true"
          "x-systemd.mount-timeout=45s"
          "fsname=mergerfs"
        ]
        ++ dataOnly;
      };
    };
}
