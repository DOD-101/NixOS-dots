{
  lib,
  config,
  osConfig,
  ...
}:
let
  cfg = config.syncthing-config;

  folders = {
    main = {
      path = "${config.home.homeDirectory}/Sync";
      ignore = ''
        .obsidian
        .trash
      '';
    };
    backgroundImgs.path = "${config.home.homeDirectory}/.background-images";
    school.path = "${config.home.homeDirectory}/Data/School-Schule";
  };
in
{
  options.syncthing-config = {
    enable = lib.mkEnableOption "enable syncthing config";
    settings = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      description = "Syncthing settings, passed to services.syncthing.settings";
    };

    folders =
      let
        mkFolderOption = path: {
          enable = lib.mkEnableOption "enable folder. Located at `${path}`";
          devices = lib.mkOption {
            type = with lib.types; listOf str;
            default = [ ];
            description = "Devices to sync with";
          };
        };
      in
      builtins.mapAttrs (_: v: (mkFolderOption v.path)) folders;
  };

  config = lib.mkIf config.syncthing-config.enable {
    services.syncthing = {
      enable = true;
      overrideDevices = true;
      overrideFolders = true;
      cert = osConfig.sops.secrets.syncthing_cert.path;
      key = osConfig.sops.secrets.syncthing_key.path;
      settings = lib.recursiveUpdate {
        folders = builtins.mapAttrs (
          k: v:
          lib.optionalAttrs v.enable {
            path = folders.${k}.path;
            devices = v.devices;
          }
        ) (lib.attrsets.filterAttrs (k: v: v.enable) cfg.folders);
        devices =
          let
            mkDevice = host: id: {
              "${host}" = {
                inherit id;
                addresses = [
                  "tcp://${host}:22000"
                  "dynamic"
                ];
              };
            };
          in
          lib.filterAttrs (k: _: k != osConfig.networking.hostName) (
            lib.mergeAttrsList [
              (mkDevice "nix101-0" "LC766C6-2Y2VVNG-AUDHDYN-AVXENF6-7ANCOXZ-QPSJM5H-CB6SLP2-YM7CKAE")
              (mkDevice "nix101-1" "I4N7SM3-CJRDFQB-44ETP7M-P3RLANS-DDZJSHJ-JEPEDUR-EEAU3LO-RMOTWAB")
              (mkDevice "nix101-3" "OJV7KN6-DU3PDZL-OQEV7OY-S45HTTS-OLBJQL2-GI4U6YT-IFB5TI7-VMGJBQS")
              {
                "android101-2".id = "4UAQP4D-Z2VXHW4-6QBVVMH-MSZ72JH-XQ5BEHO-R4NPNSV-F3XNBBZ-HVQSUAY"; # non-declarative
                # not using mkDevice because it has no hostname (because android)
              }
            ]
          );
        options = {
          localAnnounceEnabled = true;
          urAccepted = -1;
        };
      } cfg.settings;
    };

    # create folder markers
    home.file = lib.mkMerge (
      lib.mapAttrsToList (
        k: v:
        let
          folder = folders.${k};
        in
        {
          "${k}-stfolder" = {
            target = "${folder.path}/.stfolder";
            text = "";
          };

          "${k}-stignore" = {
            target = "${folder.path}/.stignore";
            text = if folder ? ignore then folder.ignore else "";
          };
        }
      ) (lib.attrsets.filterAttrs (k: v: v.enable) cfg.folders)
    );
  };
}
