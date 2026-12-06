{ ... }:

{
  services.qbittorrent = {
    enable = true;
    user = "dvcorreia";
    group = "users";
    openFirewall = true;
    serverConfig = {
      LegalNotice.Accepted = true;
      Preferences.WebUI.Username = "dvcorreia";

      # generate: nix run git+https://codeberg.org/feathecutie/qbittorrent_password -- --password '...'
      Preferences.WebUI.Password_PBKDF2 = "@ByteArray(aJ1eg7CqhVQP78q8uEMavA==:jYd7V1x4FiPoOiwpExCK+NY1EMoJWiA7M4qhxXqMOc5Fi+sj30BrXb67M4wDnmddBzQoahH0Q3TyEJo+8r/u9g==)";

      Downloads.SavePath = "/mnt/storage/media/downloads";
      Downloads.TempPathEnabled = true;
      Downloads.TempPath = "/mnt/storage/media/downloads/incomplete";
    };
  };

  systemd.tmpfiles.rules = [
    "d /mnt/storage/media/downloads 0775 dvcorreia users -"
  ];
}
