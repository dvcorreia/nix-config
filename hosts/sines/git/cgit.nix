{ config, ... }:
let
  domain = "git.dvcorreia.com";
  anubis = config.services.anubis.instances.${domain};
  forgejo = config.services.forgejo;
in
{
  services.cgit.${domain} = {
    enable = true;
    scanPath = "${forgejo.repositoryRoot}/diogo";
    # read access to the repos
    group = forgejo.group;
    # forgejo drops a git-daemon-export-ok file in public repos, so private
    # ones are neither listed nor cloneable
    settings.strict-export = "git-daemon-export-ok";
    gitHttpBackend.checkExportOkFiles = true;
  };

  # the forgejo group can read all of forgejo's state, cgit only gets the repos
  systemd.services."fcgiwrap-cgit-${domain}".serviceConfig = {
    TemporaryFileSystem = "${forgejo.stateDir}:ro";
    BindReadOnlyPaths = [ forgejo.repositoryRoot ];
  };

  services.anubis.instances.${domain} = {
    settings = {
      TARGET = " "; # subrequest auth mode, nginx serves cgit directly
      REDIRECT_DOMAINS = domain;
      OG_PASSTHROUGH = false; # no target to fetch from
    };
    policy = {
      # git clone/fetch needs to pass without a browser challenge
      extraBots = [ { import = "(data)/clients/git.yaml"; } ];
      # required for subrequest auth, otherwise a DENY (200) counts as success
      settings.status_codes = {
        CHALLENGE = 200;
        DENY = 403;
      };
    };
  };

  services.nginx.virtualHosts.${domain} = {
    enableACME = true;
    forceSSL = true;

    extraConfig = ''
      auth_request /.within.website/x/cmd/anubis/api/check;
      error_page 401 = @redirectToAnubis;
    '';

    locations."/.within.website/" = {
      proxyPass = "http://unix:${anubis.settings.BIND}";
      extraConfig = ''
        auth_request off;
        # path rules need the original uri in subrequest mode
        proxy_set_header X-Original-URI $request_uri;
        proxy_pass_request_body off;
        proxy_set_header content-length "";
      '';
    };

    locations."@redirectToAnubis".extraConfig = ''
      auth_request off;
      return 307 /.within.website/?redir=$scheme://$host$request_uri;
    '';
  };
}
