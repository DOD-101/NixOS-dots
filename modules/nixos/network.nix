{
  lib,
  config,
  pkgs,
  ...
}:
{
  options = {
    network-config = {
      enable = lib.mkEnableOption "enable network config";

      protonVpn = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Weather to install proton vpn";
      };

      tailscale = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Enable tailscale (client).";
      };
    };
  };

  config =
    let
      cfg = config.network-config;

      hmSyncthingEnabled = lib.any (user: user.services.syncthing.enable) (
        lib.attrValues config.home-manager.users
      );
    in
    lib.mkIf cfg.enable {
      networking = {
        networkmanager = {
          enable = true;
          dns = "none";
        };

        nameservers = [
          "1.1.1.1"
          "1.0.0.1"
        ];

        hosts = {
          "0.0.0.0" = [
            "paradise-s1.battleye.com"
            "test-s1.battleye.com"
            "paradiseenhanced-s1.battleye.com"
          ];
        };

        firewall = {
          allowedTCPPortRanges = [
            {
              from = 8000;
              to = 8500;
            }
          ];
          allowedUDPPortRanges = [
            {
              from = 8000;
              to = 8500;
            }
          ];
          allowedTCPPorts = lib.optionals hmSyncthingEnabled [ 22000 ];
          allowedUDPPorts = lib.optionals hmSyncthingEnabled [
            22000
            21027
          ];
        };
      };
      systemd.services.NetworkManager-wait-online.enable = false;

      # TODO: split tunneling for syncthing and other local services
      services.tailscale = {
        enable = cfg.tailscale;
        openFirewall = true;
        useRoutingFeatures = "client";
        extraSetFlags = [ "--accept-routes" ];
      };

      environment.systemPackages = lib.optionals cfg.protonVpn (
        with pkgs;
        [
          proton-vpn-cli
          proton-vpn
        ]
      );
    };
}
