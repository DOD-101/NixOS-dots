{
  config,
  lib,
  ...
}:
let
  /**
    ```
      [ string ] -> string
    ```
  */
  setFishVars = vars: lib.strings.concatLines (map (var: "set -U ${var}") vars);
in
{
  config = lib.mkIf (config.shell.name == "fish") {
    home.shell.enableFishIntegration = true;
    programs.fish = {
      enable = true;
      shellAliases = {
        "..." = "cd ../..";
        "...." = "cd ../../..";
        "....." = "cd ../../../..";
        "cg" = "cd $(git rev-parse --show-toplevel 2> /dev/null)";
      };
      binds = {
        "ctrl-y".command = "fish_clipboard_copy";
      };
      functions = {
        mkcd = "mkdir -p $argv[1] && cd $argv[1]";
        __disown_last_command = ''
          if test -z (commandline)
            exit
          else
            commandline -a ' & disown'
          end
        '';
        __toggle_prefix = ''
          set -l prefix $argv[1]
          set -l cmd (commandline)
          set -l indent (string match -r "^[[:space:]]*" -- "$cmd")
          set -l rest (string sub -s (math (string length -- "$indent") + 1) -- "$cmd")
          if string match -q -- "$prefix*" "$cmd"
            set cmd (string sub -s (math (string length -- $prefix) + 1) -- "$cmd")
          else if string match -q -- "$prefix*" "$rest"
            set rest (string sub -s (math (string length -- $prefix) + 1) -- "$rest")
            set cmd "$indent$rest"
          else
            set cmd "$indent$prefix$rest"
          end
          commandline -r -- "$cmd"
          commandline -f end-of-line
        '';

        __sudo_command = "__toggle_prefix 'sudo '";
        # the space before the command hides it from history
        __hide_command = "__toggle_prefix ' '";

      };
      interactiveShellInit = ''
        fish_vi_key_bindings

        bind -M insert \cd __disown_last_command
        bind -M default \cd __disown_last_command

        bind -M insert \cs __sudo_command
        bind -M default \cs __sudo_command

        bind -M insert \ch __hide_command
        bind -M default \ch __hide_command

        set -U fish_greeting

        # fish theme
        ${setFishVars config.theme.fish.theme}

        if test "$(tty)" = "/dev/tty1"
            if command -v Hyprland &> /dev/null
                start-hyprland
            else if command -v fastfetch &> /dev/null
                fastfetch
            else
                echo "Current time: $(date)"
            end
        end
      '';
    };
  };
}
