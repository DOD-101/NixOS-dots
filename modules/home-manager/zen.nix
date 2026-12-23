{
  config,
  osConfig,
  lib,
  inputs,
  pkgs,
  ...
}:
let
  zenBranch = "beta";
  cfg = config.zen-config;
  theme = config.theme.zen-browser;

  renderScss =
    name: scss:
    pkgs.runCommand "zen-browser-${name}.css" { nativeBuildInputs = [ pkgs.dart-sass ]; } ''
      sass --no-source-map --style=expanded ${pkgs.writeText "zen-browser-${name}.scss" scss} $out
    '';
in
{
  imports = [
    inputs.zen-browser.homeModules.${zenBranch}
  ];

  options.zen-config = {
    enable = lib.mkEnableOption "enable zen config";
    cmd = lib.mkOption {
      type = lib.types.str;
      default = "zen-${zenBranch}";
      description = "Read only value for the command used to launch zen browser.";
      readOnly = true;
    };
  };

  config =
    let
      mkExtensionEntry =
        {
          url,
        }:
        {
          install_url = url;
          installation_mode = "force_installed";
          private_browsing = true;
        };

      mkExtensionSettings =
        urls:
        builtins.listToAttrs (
          map (entry: {
            name = entry.name;
            value = mkExtensionEntry {
              url = entry.url;
            };
          }) urls
        );

      extensions' = with pkgs.nur.repos.rycee.firefox-addons; [
        ublock-origin
        darkreader
        vimium
        keepassxc-browser
        privacy-badger
        clearurls
        youtube-shorts-block
        dictionary-german
      ];

      extensionsData = map (ext: {
        name = ext.addonId;
        url = ext.src.url;
      }) extensions';
    in
    lib.mkIf cfg.enable {

      programs.zen-browser = {
        enable = true;
        setAsDefaultBrowser = true;
        languagePacks = [
          "en-US"
          "de"
        ];

        nativeMessagingHosts = with pkgs; [
          keepassxc
        ];

        policies = {
          AutofillAddressEnabled = true;
          AutofillCreditCardEnabled = false;
          DisableAppUpdate = true;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DisableTelemetry = true;
          DontCheckDefaultBrowser = true;
          OfferToSaveLogins = false;
          EnableTrackingProtection = {
            Value = true;
            Locked = true;
            Cryptomining = true;
            Fingerprinting = true;
          };
          SanitizeOnShutdown = {
            FormData = true;
            Cache = true;
          };
          DNSOverHTTPS = {
            Enabled = true;
            ProviderURL = "https://cloudflare-dns.com/dns-query";
            Fallback = true;
            Locked = true;
          };
          ExtensionSettings = (mkExtensionSettings extensionsData);
        };

        profiles.default = rec {
          id = 0;
          name = "default";
          isDefault = true;

          extensions = {
            packages = extensions';
            force = true;
            settings = {
              "addon@darkreader.org".settings = {
                schemeVersion = 2;

                enabled = true;
                enabledByDefault = true;
                syncSettings = false;
                syncSitesFixes = false;
                fetchNews = false;
                enabledFor = [ ];
                disabledFor = [
                  "localhost"
                  "127.0.0.1"
                  "dod-101.github.io"
                ];

                previewNewDesign = true;
                theme = {
                  "mode" = 1;
                  "brightness" = 100;
                  "contrast" = 100;
                  "grayscale" = 0;
                  "sepia" = 0;
                  "useFont" = false;
                  "fontFamily" = "Open Sans";
                  "textStroke" = 0;
                  "engine" = "dynamicTheme";
                  "stylesheet" = "";
                  "darkSchemeBackgroundColor" = "#0ff1f5";
                  "darkSchemeTextColor" = "#ff0000";
                  "lightSchemeBackgroundColor" = "#dcdad7";
                  "lightSchemeTextColor" = "#181a1b";
                  "scrollbarColor" = "auto";
                  "selectionColor" = "auto";
                  "styleSystemControls" = false;
                  "lightColorScheme" = "Default";
                  "darkColorScheme" = "Default";
                  "immediateModify" = false;
                }
                // theme.darkreader-theme;

                "automation" = {
                  "enabled" = false;
                  "mode" = "";
                  "behavior" = "OnOff";
                };

                previewNewestDesign = false;
                enableForPDF = true;
                enableForProtectedPages = false;
                enableContextMenus = false;

                "detectDarkTheme" = true;
                "displayedNews" = [ ];
                "readNews" = [ ];

                "installation" = {
                  "date" = 1767057657601;
                  "reason" = "install";
                  "version" = "4.9.118";
                };
              };

              # TODO: Implement https://github.com/philc/vimium/issues/4600 Upstream OR just write my own fork
              # "{d7742d87-e61d-4b78-b8a1-b469842139fa}".settings = {
              #   settingsVersion = "2.3.1";
              #   userDefinedLinkHintCss = theme.vimium-css;
              # };
            };
          };

          containersForce = true;
          containers = {
            General = {
              color = "blue";
              icon = "briefcase";
              id = 1;
            };
          };
          spacesForce = true;
          spaces = {
            "Default" = {
              id = "14d15d3e-b1d5-44dc-b8c2-daf59e3b7d12";
              icon = "🚀";
              position = 1000;
              container = containers.General.id;
            };
            "School" = {
              id = "b8de8bcb-21a0-4416-b763-6691cbc9b9a6";
              icon = "📖";
              position = 2000;
              container = containers.General.id;
            };
          };
          pinsForce = true;
          pins = {
            "mail" = {
              id = "c884e045-d180-404d-9883-0fb2eb3dc2b7";
              container = containers.General.id;
              url = "https://mail.proton.me";
              isEssential = true;
              position = 101;
            };
            "open-webui" = lib.mkIf osConfig.services.open-webui.enable {
              id = "9cd553a6-ef77-4ad6-80f0-61e9ccc5aba4";
              url = "http://localhost:${toString osConfig.services.open-webui.port}/";
              container = containers.General.id;
              isEssential = true;
              position = 201;
            };
          };

          userChrome = renderScss "userChrome" theme.userChrome;
          userContent = renderScss "userContent" theme.userContent;

          search = {
            force = true;
            default = "ddg";
            privateDefault = "ddg";
          };

          bookmarks = {
            force = true;
            settings = [
              {
                name = "Noogle";
                tags = [
                  "wiki"
                  "nix"
                ];
                url = "https://noogle.dev";
              }
              {
                name = "NixOS Wiki";
                tags = [
                  "wiki"
                  "nix"
                ];
                url = "https://wiki.nixos.org/wiki/NixOS_Wiki";
              }
              {
                name = "Tailscale Console";
                url = "https://console.tailscale.com/";
              }
              {
                name = "Color conversions";
                tags = [
                  "wiki"
                  "colors"
                  "lookup"
                ];
                url = "http://brucelindbloom.com/index.html";
              }
              {
                name = "Color tools";
                tags = [
                  "tools"
                  "colors"
                ];
                url = "https://colordesigner.io/";
              }
              {
                name = "Color scheme creator";
                tags = [
                  "tools"
                  "colors"
                ];
                url = "https://www.realtimecolors.com/";
              }
              {
                name = "Github Profile DOD-101";
                tags = [
                  "github"
                  "dod-101"
                  "code"
                ];
                url = "https://github.com/DOD-101";
              }
              {
                name = "Catppuccin";
                tags = [
                  "colors"
                  "colorscheme"
                ];
                url = "https://catppuccin.com/";
              }
            ]
            ++ lib.optionals config.syncthing-config.enable [
              {
                name = "Syncthing web-ui";
                tags = [
                  "syncthing"
                  "web-ui"
                ];
                url = "http://localhost:8384/";
              }
            ];
          };

          settings = {
            "browser.aboutConfig.showWarning" = false;
            "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
            "extensions.activeThemeID" = "firefox-compact-dark@mozilla.org";
            "extensions.autoDisableScopes" = 0;
            "ui.systemUsesDarkTheme" = 1;
            "browser.translations.neverTranslateLanguages" = "de";
            "general.autoScroll" = true;

            # Disable irritating first-run stuff
            "browser.disableResetPrompt" = true;
            "browser.download.panel.shown" = true;
            "browser.feeds.showFirstRunUI" = false;
            "browser.messaging-system.whatsNewPanel.enabled" = false;
            "browser.rights.3.shown" = true;
            "browser.shell.checkDefaultBrowser" = false;
            "browser.shell.defaultBrowserCheckCount" = 1;
            "browser.startup.homepage_override.mstone" = "ignore";
            "browser.uitour.enabled" = false;
            "startup.homepage_override_url" = "";
            "trailhead.firstrun.didSeeAboutWelcome" = true;
            "browser.bookmarks.restore_default_bookmarks" = false;
            "browser.bookmarks.addedImportButton" = true;
            "zen.welcome-screen.seen" = true;
          };
        };
      };

      home.packages = with pkgs; [
        (writeShellScriptBin "zen" ''
          zen-${zenBranch} $@ 2>/dev/null & disown
        '')
      ];
    };
}
