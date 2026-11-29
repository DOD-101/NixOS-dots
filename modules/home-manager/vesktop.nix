{
  config,
  common,
  lib,
  ...
}@args:
# If vesktop breaks:
#
# ```js
# await Vencord.Updater.checkForUpdates()
# await Vencord.Updater.update()
# VesktopNative.app.relaunch()
# ```
common.mkSimpleConfigModule "vesktop" {
  programs.vesktop = {
    enable = true;

    settings = {
      appBadge = true;
      arRPC = true;
      autoStartMinimized = false;
      checkUpdates = false;
      clickTrayToShowHide = false;
      disableMinSize = false;
      disableSmoothScroll = false;
      discordBranch = "stable";
      enableMenu = false;
      enableRoundedCorners = true;
      enableShadow = true;
      enableSplashScreen = true;
      enableTaskbarFlashing = false;
      hardwareAcceleration = true;
      hardwareVideoAcceleration = true;
      hardwareVideoEncoding = true;
      minimizeToTray = false;
      nativeTitleBar = false;
      openLinksWithElectron = false;
      spellCheckLanguages = [
        "en-US"
        "en"
        "de"
      ];
      splashBackground = config.theme.color.background;
      splashColor = config.theme.color.foreground;
      splashPixelated = false;
      splashTheming = true;
      staticTitle = false;
      transparencyOption = "none";
      tray = false;
      webRTCIPHandlingPolicy = "default";
    };

    vencord = {
      themes = {
        current = config.theme.discord.theme;
      };

      settings = {
        autoUpdate = true;
        autoUpdateNotification = true;
        notifyAboutUpdates = true;
        hardwareAcceleration = true;
        videoHardwareAcceleration = true;
        enabledThemes = [ "current.css" ];

        plugins = {
          CallTimer.enabled = true;

          Settings = {
            enabled = true;
          };

          BetterSettings = {
            enabled = true;
            disableFade = true;
            eagerLoad = true;
            organizeMenu = true;
          };

          FriendsSince.enabled = true;
          NoDevtoolsWarning.enabled = true;
          customIdle = {
            enable = true;
            idleTimeout = 0;
            remainInIdle = true;
          };
        };
      };
    };
  };

  # since
  home.file."${config.xdg.configHome}/vesktop/settings.json".force = lib.mkForce true;
} args
