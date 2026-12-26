{ config, ... }:
let
  forgejo = config.services.forgejo;
in
{
  imports = [
    ./forgejo.nix
    ./cgit.nix
  ];

  # git-http-backend refuses to serve repos owned by another user
  programs.git = {
    enable = true;
    config.safe.directory = "${forgejo.repositoryRoot}/*";
  };
}
