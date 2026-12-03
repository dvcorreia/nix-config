{
  config,
  inputs,
  pkgs,
  ...
}:
let
  domain = "git.dvcorreia.com";
  anubis = config.services.anubis.instances.${domain};
in
{
  services.cgit.${domain} = {
    enable = true;
    scanPath = "/var/lib/git";
    # repos are owned by git, avoids git's "dubious ownership" check
    user = "git";
    group = "git";
    # anonymous read-only clone over https; push stays ssh-only
    gitHttpBackend.checkExportOkFiles = false;
  };

  # dedicated push user: git@<host>:myrepo.git, shell limited to git commands
  users.users.git = {
    isSystemUser = true;
    group = "git";
    home = "/var/lib/git";
    createHome = true;
    shell = pkgs.git; # git-shell
    openssh.authorizedKeys.keys = map (key: "restrict ${key}") (
      with inputs.self.sshKeys;
      [
        dvcorreia
        yubikey1-ed25519-sk
      ]
    );
  };
  users.groups.git = { };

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
