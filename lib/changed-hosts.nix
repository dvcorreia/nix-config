# lists the system configurations of a flake whose derivation differs from
# another revision of that same flake, so CI only builds what actually changed:
#
#   changedHosts = import ./lib/changed-hosts.nix self;
#   changedHosts (builtins.getFlake "git+file:///path/to/repo?rev=<base>")
#   => { nixos = [ "nas" "sines" ]; darwin = [ ]; }

head: base:

let
  drvPath =
    flake: kind: host:
    flake.${kind}.${host}.config.system.build.toplevel.drvPath or null;

  changed =
    kind:
    builtins.filter (host: drvPath base kind host != drvPath head kind host) (
      builtins.attrNames (head.${kind} or { })
    );
in
{
  nixos = changed "nixosConfigurations";
  darwin = changed "darwinConfigurations";
}
