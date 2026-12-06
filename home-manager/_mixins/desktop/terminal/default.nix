{
  pkgs,
  config,
  lib,
  ...
}:
{
  programs = {
    alacritty = lib.mkIf config.vars.is.workstation {
      enable = true;
      settings = {
        general.import = with pkgs; [ alacritty-theme.gruvbox_dark ];
        terminal = {
          shell = {
            program = "${pkgs.fish}/bin/fish";
          };
        };
        font = {
          size = 13;
          normal = {
            family = "FiraCode Nerd Font";
          };
        };
        window = {
          decorations = "none";
          padding = {
            x = 2;
            y = 2;
          };
        }
        // lib.optionalAttrs config.vars.is.darwin {
          option_as_alt = "OnlyLeft";
        };
        selection = {
          save_to_clipboard = false;
          semantic_escape_chars = ",│`|:\"' ()[]{}<>";
        };
        keyboard = {
          bindings = [
            {
              action = "Paste";
              key = "V";
              mods = "Command|Shift";
            }
            {
              action = "Copy";
              key = "C";
              mods = "Command|Shift";
            }
            {
              chars = builtins.fromJSON ''"\u0001" '';
              key = "A";
              mods = "Command";
            }
            {
              chars = builtins.fromJSON ''"\u0003" '';
              key = "C";
              mods = "Command";
            }
            {
              chars = builtins.fromJSON ''"\u0004" '';
              key = "D";
              mods = "Command";
            }
            {
              chars = builtins.fromJSON ''"\u0005" '';
              key = "E";
              mods = "Command";
            }
            {
              chars = builtins.fromJSON ''"\u0015" '';
              key = "U";
              mods = "Command";
            }
            {
              chars = builtins.fromJSON ''"\u0017" '';
              key = "W";
              mods = "Command";
            }
            # search back and forth through shell prompts
            {
              key = "Up";
              mods = "Shift|Command";
              action = "SearchBackward";
            }
            {
              key = "Up";
              mods = "Shift|Command";
              mode = "Search";
              chars = "${config.vars.promptChar}";
            }
            {
              key = "Down";
              mods = "Shift|Command";
              action = "SearchForward";
            }
            {
              key = "Down";
              mods = "Shift|Command";
              mode = "Search";
              chars = "${config.vars.promptChar}";
            }
          ];
        };
      };
    };

    zellij = lib.mkIf config.vars.is.workstation {
      enable = true;
      settings = {
        default_shell = "${pkgs.fish}/bin/fish";
        default_layout = "compact";
        theme = "gruvbox-dark";
        pane_frames = false;
        simplified_ui = true;
        show_startup_tips = false;
        session_serialization = false;
      };
      extraConfig = ''
        keybinds clear-defaults=true {
          normal {
            // Tabs
            bind "Alt t" { NewTab; }
            bind "Alt [" { GoToPreviousTab; }
            bind "Alt ]" { GoToNextTab; }
            bind "Alt 1" { GoToTab 1; }
            bind "Alt 2" { GoToTab 2; }
            bind "Alt 3" { GoToTab 3; }
            bind "Alt 4" { GoToTab 4; }
            bind "Alt 5" { GoToTab 5; }
            bind "Alt 6" { GoToTab 6; }
            bind "Alt 7" { GoToTab 7; }
            bind "Alt 8" { GoToTab 8; }
            bind "Alt 9" { GoToTab 9; }

            // Splits
            bind "Alt d" { NewPane "Down"; }
            bind "Alt r" { NewPane "Right"; }
            bind "Alt w" { CloseFocus; }

            // Pane navigation
            bind "Alt h" "Alt Left" { MoveFocus "Left"; }
            bind "Alt j" "Alt Down" { MoveFocus "Down"; }
            bind "Alt k" "Alt Up" { MoveFocus "Up"; }
            bind "Alt l" "Alt Right" { MoveFocus "Right"; }
          }
        }
      '';
    };
  };
}
