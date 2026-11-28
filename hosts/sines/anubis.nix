{ config, ... }:
{
  services.anubis.defaultOptions.settings = {
    SERVE_ROBOTS_TXT = true;

    # keep social media link previews working through the challenge
    OG_PASSTHROUGH = true;
  };

  # anubis runs with DynamicUser; nginx needs the group to reach its unix sockets
  users.users.nginx.extraGroups = [ config.users.groups.anubis.name ];
}
