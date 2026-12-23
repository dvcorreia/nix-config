{
  config,
  lib,
  pkgs,
  ...
}:
{
  age.secrets.gh-actions-runner-dvcorreia-nix-config = {
    file = ../../secrets/gh-actions-runner-dvcorreia-nix-config.age;
  };

  services.github-runners.dvcorreia-nix-config = {
    enable = true;
    package = pkgs.unstable.github-runner;
    nodeRuntimes = [ "node24" ];

    name = "proart-7950x";
    url = "https://github.com/dvcorreia/nix-config";

    # let systemd allocate a dynamic user & group
    user = null;
    group = null;

    tokenFile = config.age.secrets.gh-actions-runner-dvcorreia-nix-config.path;

    extraLabels = [
      "nixos"
      pkgs.stdenv.hostPlatform.system
    ];

    serviceOverrides = {
      # module defaults to Restart=no for non-ephemeral runners, so OOM kills
      # and self-updates leave the runner dead until manually restarted
      Restart = lib.mkForce "always";
      CPUQuota = "800%"; # 8 cores
      TasksMax = 8192;
      MemoryMax = "32G";
      MemorySwapMax = "48G";
      OOMScoreAdjust = 500; # kill first if the system runs out of memory
    };
  };

  # CI results have no gc roots, so a periodic gc throws away every other
  # host's closure and the next run fetches and builds it all again. Collect
  # only when the disk fills up instead.
  nix.gc.automatic = lib.mkForce false;
  nix.settings = {
    min-free = 100 * 1024 * 1024 * 1024; # 100 GiB
    max-free = 300 * 1024 * 1024 * 1024; # 300 GiB
  };

  # The runner multiplexes its long-poll on a single long-lived connection.
  # When that flow dies silently, the runner retries the dead connection for
  # ~1.5h before exiting, so restart it as soon as a connect error appears.
  # Workaround for https://github.com/actions/runner/issues/4090
  # and https://github.com/actions/runner/issues/4820, remove once fixed.
  systemd.services.github-runner-dvcorreia-nix-config-watchdog = {
    description = "Restart GitHub runner when its long-poll connection is stuck";
    path = [ pkgs.procps ];
    serviceConfig.Type = "oneshot";
    script = ''
      svc=github-runner-dvcorreia-nix-config.service
      # connect errors also show up mid-job, where a restart kills the job
      if pgrep -f Runner.Worker > /dev/null; then
        exit 0
      fi
      if systemctl is-active --quiet "$svc" \
        && journalctl -u "$svc" -q -g "Runner connect error" \
          --since "$(systemctl show -P ActiveEnterTimestamp "$svc")"; then
        systemctl restart "$svc"
      fi
    '';
  };

  systemd.timers.github-runner-dvcorreia-nix-config-watchdog = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "1min";
      OnUnitActiveSec = "1min";
    };
  };
}
