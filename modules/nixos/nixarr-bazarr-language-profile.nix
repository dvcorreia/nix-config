# bazarr only searches for subtitles of series and movies that have a language
# profile, nixarr can't declare one, so set it through the bazarr API
{
  config,
  lib,
  pkgs,
  ...
}:

let
  nixarr = config.nixarr;
  globals = config.util-nixarr.globals;
  cfg = nixarr.bazarr.settings-sync.language-profile;

  profileId = 1;

  profile = {
    inherit profileId;
    inherit (cfg) name;
    cutoff = null;
    items = lib.imap1 (id: language: {
      inherit id language;
      hi = "False";
      forced = "False";
      audio_exclude = "False";
      audio_only_include = "False";
    }) cfg.languages;
    mustContain = [ ];
    mustNotContain = [ ];
    originalFormat = false;
    tag = null;
  };

  sync = pkgs.writeShellApplication {
    name = "bazarr-sync-language-profile";
    runtimeInputs = with pkgs; [
      curl
      jq
    ];
    text = ''
      url=http://127.0.0.1:${toString nixarr.bazarr.port}
      key=$(cat ${nixarr.stateDir}/secrets/bazarr.api-key)
      api() { curl -fsS -H "X-API-KEY: $key" "$@"; }

      # replaces every profile, so profiles made in the UI are removed
      api -X POST "$url/api/system/settings" \
        ${lib.concatMapStringsSep " " (l: "--data-urlencode languages-enabled=${l}") cfg.languages} \
        --data-urlencode ${lib.escapeShellArg "languages-profiles=${builtins.toJSON [ profile ]}"} \
        --data-urlencode settings-general-serie_default_enabled=true \
        --data-urlencode settings-general-serie_default_profile=${toString profileId} \
        --data-urlencode settings-general-movie_default_enabled=true \
        --data-urlencode settings-general-movie_default_profile=${toString profileId}

      # defaults only apply to new imports, give existing items without a profile this one
      series=$(api "$url/api/series?length=-1" \
        | jq -r '[.data[] | select(.profileId == null) | "seriesid=\(.sonarrSeriesId)&profileid=${toString profileId}"] | join("&")')
      if [ -n "$series" ]; then api -X POST -d "$series" "$url/api/series"; fi

      movies=$(api "$url/api/movies?length=-1" \
        | jq -r '[.data[] | select(.profileId == null) | "radarrid=\(.radarrId)&profileid=${toString profileId}"] | join("&")')
      if [ -n "$movies" ]; then api -X POST -d "$movies" "$url/api/movies"; fi
    '';
  };
in
{
  options.nixarr.bazarr.settings-sync.language-profile = {
    enable = lib.mkEnableOption ''
      a declarative bazarr language profile, used as the default for new and
      existing series and movies, it replaces any profile made in the UI
    '';

    name = lib.mkOption {
      type = lib.types.str;
      default = "Default";
      description = "Name of the language profile.";
    };

    languages = lib.mkOption {
      type = lib.types.nonEmptyListOf lib.types.str;
      example = [
        "en"
        "pt"
      ];
      description = "ISO 639-1 codes of the subtitle languages to search for, in order of preference.";
    };
  };

  config = lib.mkIf (nixarr.enable && nixarr.bazarr.enable && cfg.enable) {
    # the api key nixarr's bazarr-api.service extracts is only readable by this group
    users.users.${globals.bazarr.user}.extraGroups = [ "bazarr-api" ];

    systemd.services.bazarr-sync-language-profile = {
      description = "Sync Bazarr language profile";
      # bazarr-api.service only finishes once bazarr answers on its API
      after = [
        "bazarr-api.service"
        "bazarr-sync-config.service"
      ];
      wants = [ "bazarr-api.service" ];
      # a switch only starts new units pulled in by an active target, bazarr.service alone
      # would leave this one waiting for a reboot
      wantedBy = [
        "multi-user.target"
        "bazarr.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        User = globals.bazarr.user;
        Group = globals.bazarr.group;
        ExecStart = lib.getExe sync;
      };
    };
  };
}
