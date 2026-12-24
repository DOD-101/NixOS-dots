{
  lib,
  config,
  pkgs,
  common,
  ...
}@args:
let
  cfgSource = config.theme.qBittorent.theme.source or null;
  cfgText = config.theme.qBittorent.theme.text or null;

  theme =
    if cfgSource != null then
      cfgSource
    else if cfgText != null then
      builtins.toFile "theme.qbtheme" cfgText
    else
      null;

  wrapper = pkgs.writeShellApplication {
    name = "qbittorrent-setup";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.crudini
    ];
    text = ''
      CONF="''${XDG_CONFIG_HOME:-$HOME/.config}/qBittorrent/qBittorrent.conf"
      mkdir -p "$(dirname "$CONF")"

      set_pref() {
        crudini --ini-options=nospace --set "$CONF" Preferences "$1" "$2"
      }

      ${
        if theme != null then
          ''
            set_pref 'General\UseCustomUITheme' true
            set_pref 'General\CustomUIThemePath' ${lib.escapeShellArg "${theme}"}
          ''
        else
          ''
            set_pref 'General\UseCustomUITheme' false
          ''
      }
    '';
  };
in
common.mkSimpleConfigModule "qbittorrent" {
  home.packages = [
    (pkgs.symlinkJoin {
      name = "qbittorrent-wrapped";
      paths = [ pkgs.qbittorrent ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/qbittorrent --run ${lib.getExe wrapper}
      '';
    })
  ];
} args
