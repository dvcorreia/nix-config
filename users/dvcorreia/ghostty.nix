{
  currentSystem,
  lib,
  pkgs,
  ...
}:

let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
in
{
  # Apple's /bin/zsh looks up the terminal before TERMINFO_DIRS is set
  home.file.".terminfo/78/xterm-ghostty" = lib.mkIf isDarwin {
    source = "${pkgs.ghostty-bin.terminfo}/share/terminfo/78/xterm-ghostty";
  };

  programs.ghostty = {
    enable = currentSystem != "aarch64-linux";

    package = if !isDarwin then pkgs.unstable.ghostty else null;

    enableBashIntegration = true;
    enableZshIntegration = true;

    settings = {
      theme = "dark:Aizen Dark,light:Aizen Light";
      font-thicken = isDarwin;
      window-padding-x = 8;
      window-padding-y = 4;
      window-padding-balance = true;
      window-padding-color = "extend";
      window-decoration = "auto";
      window-theme = "system";

      macos-secure-input-indication = false;
    };
  };
}
