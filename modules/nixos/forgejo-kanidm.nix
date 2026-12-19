{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.forgejo.kanidm;
  forgejo = config.services.forgejo;
  inherit (forgejo.settings) server;

  client = config.services.kanidm.provision.systems.oauth2.forgejo;
  issuer = "${config.services.kanidm.server.settings.origin}/oauth2/openid/forgejo";
  provider = "kanidm";
  group = "forgejo_users";
in
{
  options.services.forgejo.kanidm = {
    enable = lib.mkEnableOption "Kanidm authentication for Forgejo";

    users = lib.mkOption {
      type = lib.types.attrsOf (lib.types.attrsOf lib.types.str);
      default = { };
      example = {
        alice = {
          laptop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFakeKey alice@laptop";
        };
      };
      description = ''
        Kanidm persons allowed to sign in to Forgejo and their SSH public
        keys, keyed by person name and key tag. Existing keys for configured
        persons are replaced.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.kanidm.provision = {
      groups.${group}.members = lib.attrNames cfg.users;

      systems.oauth2.forgejo = {
        displayName = "Forgejo";
        originUrl = "${server.ROOT_URL}user/oauth2/${provider}/callback";
        originLanding = "${server.ROOT_URL}user/oauth2/${provider}";
        basicSecretFile = "/var/lib/kanidm-oauth2/forgejo";
        preferShortUsername = true;
        scopeMaps.${group} = [
          "openid"
          "profile"
          "email"
          "ssh_publickeys"
        ];
      };
    };

    services.forgejo.settings = {
      server.LANDING_PAGE = "login";

      # Accounts only come from Kanidm; the first one to sign in becomes admin.
      service = {
        ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
        ENABLE_INTERNAL_SIGNIN = false;
      };
      oauth2_client.ENABLE_AUTO_REGISTRATION = true;
    };

    systemd.services.forgejo = {
      wants = [ "kanidm.service" ];
      after = [ "kanidm.service" ];
      serviceConfig.LoadCredential = [ "oauth2-client-secret:${client.basicSecretFile}" ];

      preStart =
        let
          exe = lib.getExe forgejo.package;
          discovery = "${issuer}/.well-known/openid-configuration";
          args = lib.escapeShellArgs [
            "--name"
            provider
            "--provider"
            "openidConnect"
            "--key"
            "forgejo"
            "--auto-discover-url"
            discovery
            "--scopes"
            "profile"
            "--scopes"
            "email"
            "--scopes"
            "ssh_publickeys"
            "--attribute-ssh-public-key"
            "ssh_publickeys"
          ];
        in
        lib.mkAfter ''
          # Forgejo only runs OIDC discovery when a source is added and at
          # startup, so wait for the issuer or sign-in stays broken.
          ${lib.getExe pkgs.curl} --fail --silent --output /dev/null \
            --retry 30 --retry-delay 2 --retry-max-time 60 --retry-all-errors \
            ${discovery}

          # authentication sources live in the database
          id=$(${exe} admin auth list | grep -w ${provider} | cut -f1 || true)
          if [ -n "$id" ]; then
            cmd="update-oauth --id $id"
          else
            cmd=add-oauth
          fi
          ${exe} admin auth $cmd ${args} \
            --secret "$(< "$CREDENTIALS_DIRECTORY/oauth2-client-secret")"
        '';
    };

    # kanidm-provision can't manage ssh keys, so they are pushed with the cli.
    # Forgejo syncs them from the ssh_publickeys claim on every sign-in.
    systemd.services.kanidm-ssh-keys = lib.mkIf (cfg.users != { }) {
      description = "Provision kanidm SSH public keys";
      wantedBy = [ "multi-user.target" ];
      requires = [ "kanidm.service" ];
      after = [ "kanidm.service" ];
      path = [
        config.services.kanidm.package
        pkgs.jq
      ];
      environment = with config.services.kanidm.provision; {
        KANIDM_URL = instanceUrl;
        KANIDM_ACCEPT_INVALID_CERTS = lib.boolToString acceptInvalidCerts;
        KANIDM_NAME = "idm_admin";
      };
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = "kanidm";
        RuntimeDirectory = "kanidm-ssh-keys";
      };
      script = ''
        export HOME=$RUNTIME_DIRECTORY

        # same way the kanidm module gets an admin session to provision
        KANIDM_PASSWORD=$(kanidmd scripting recover-account -c /etc/kanidm/server.toml idm_admin | jq -r .output)
        export KANIDM_PASSWORD
        kanidm login

        ${lib.concatStrings (
          lib.mapAttrsToList (person: sshKeys: ''
            kanidm person ssh list-publickeys ${lib.escapeShellArg person} | sed -n 's/^\([^:]*\): .*/\1/p' | while read -r tag; do
              kanidm person ssh delete-publickey ${lib.escapeShellArg person} "$tag"
            done
            ${lib.concatStrings (
              lib.mapAttrsToList (tag: key: ''
                kanidm person ssh add-publickey ${lib.escapeShellArg person} ${lib.escapeShellArg tag} ${lib.escapeShellArg key}
              '') sshKeys
            )}
          '') cfg.users
        )}
      '';
    };
  };
}
