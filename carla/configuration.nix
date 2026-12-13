{
  pkgs,
  config,
  agenix,
  ...
}:

{
  imports = [
    ./vars.nix
    ../nixos
    ../home-manager/init.nix
  ];

  determinateNix = {
    enable = true;
    customSettings = {
      experimental-features = "nix-command flakes";
      extra-experimental-features = "parallel-eval";
      lazy-trees = true;
      eval-cores = 0; # Enable parallel evaluation across all cores

      # Increase download parallelism for faster substitution
      max-substitution-jobs = 64;
      http-connections = 128;
      connect-timeout = 10;

      warn-dirty = false;

      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        # nix-ci.com cache
        "nix-ci:g3xV5BDTLtIBZr/A00IU1x0EtKKlb7YLgBN2SgYgM6A="
      ];
    };

    determinateNixd = {
      authentication.additionalNetrcSources = [
        # nix-ci.com cache
        "/Users/martynas/.netrc"
      ];
    };
  };

  system = {
    primaryUser = "martynas";
    stateVersion = 6;

    defaults = {
      finder = {
        NewWindowTarget = "Other";
        NewWindowTargetPath = "file:///Users/martynas/Downloads";
        ShowPathbar = true;
      };
      dock = {
        wvous-br-corner = 1; # disables hot bottom-right corner
        orientation = "right";
        mru-spaces = false;
        persistent-apps = [ ];
        persistent-others = [ ];
      };
      hitoolbox.AppleFnUsageType = "Do Nothing";
      NSGlobalDomain = {
        AppleEnableSwipeNavigateWithScrolls = false; # disable two-finger swipe to navigate back/forward
        ApplePressAndHoldEnabled = false;
      };
    };

    activationScripts.postActivation.text = ''
      echo "Kickstarting yabai scripting addition, so it runs on the new dock." >&2
      while ! pgrep -x Dock > /dev/null; do
        sleep 0.5
      done
      sleep 1  # give Dock a moment to fully initialize
      launchctl kickstart -k system/org.nixos.yabai-sa
      # and restart yabai itself
      launchctl stop org.nixos.yabai && launchctl start org.nixos.yabai
    '';
  };

  nixpkgs.hostPlatform = "aarch64-darwin";

  environment.systemPackages = [
    (
      let
        agenixPkg = agenix.packages.${pkgs.stdenv.hostPlatform.system}.default;
      in
      pkgs.symlinkJoin {
        inherit (agenixPkg) name;
        paths = [ agenixPkg ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          # determinate nix adds quite a few config options that regular nix does not use
          # agenix bundles refular nix, which then complains when reading determinate nix config file
          # set nix conf dir to empty to avoid warnings about determinate nix settings in /etc/nix/nix.conf
          wrapProgram $out/bin/agenix --set-default NIX_CONF_DIR /var/empty
        '';
      }
    )
  ];

  # This will allow to use nix-darwin with Determinate. Some nix-darwin
  # functionality that relies on managing the Nix installation, like the
  # `nix.*` options to adjust Nix settings or configure a Linux builder,
  # will be unavailable.
  nix.enable = false;

  homebrew = {
    enable = true;
    onActivation.cleanup = "none"; # Keep manually installed brew packages untouched
  };

  services = {
    xquartz = {
      enable = true;
      configureSsh = true;
    };
    yabai = {
      enable = true;
      enableScriptingAddition = true;
      package = pkgs.yabai.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          # Recover untracked windows (e.g. Firefox torn-off tabs) when they gain focus.
          # Upstream issue: https://github.com/asmvik/yabai/issues/2837
          (pkgs.fetchpatch {
            url = "https://github.com/wcass77/yabai/commit/da729441fe6198ea9a0ca6b6940050fdb4b72f89.patch";
            hash = "sha256-q7rD/2iAOWbREP0GT+M58C6Bi5Excr4XIxKPD8e81Sc=";
          })
        ];
      });
      config = {
        window_gap = 2;
        window_shadow = "off";

        layout = "bsp";
        auto_balance = "off";
        window_placement = "second_child";
        split_ratio = 0.5;

        mouse_follows_focus = "off";
        focus_follows_mouse = "autofocus";

        mouse_modifier = "ctrl";
        mouse_action1 = "resize";
        mouse_action2 = "move";

        window_opacity = "on";
        active_window_opacity = "1.0";
        normal_window_opacity = "1.0";
      };
      extraConfig = ''
        # Recover any hidden scratchpads if yabai restarts (e.g. on darwin-rebuild)
        yabai -m window --scratchpad recover

        # Quake-style top half, centered with 1/4 width margin on each side: grid=rows:cols:start-x:start-y:width:height
        yabai -m rule --add app="^Alacritty$" title="^Scratchpad$" scratchpad=term grid=2:4:1:0:2:1

        # Float Finder because macOS native tabs are exposed as separate windows and break BSP tiling
        yabai -m rule --add app="^Finder$" manage=off
        yabai -m rule --add app="^ForkLift$" manage=off

        yabai -m rule --apply
      '';
    };
    skhd = {
      enable = true;
      skhdConfig = ''
        ctrl - return : open -n -a ${pkgs.alacritty}/Applications/Alacritty.app

        # toggle scratchpad terminal, launch if not running
        # dynamic title disabled, so fish would not change it
        alt - space : yabai -m window --toggle term || open -n -a ${pkgs.alacritty}/Applications/Alacritty.app --args --title Scratchpad -o 'window.dynamic_title=false' -e ${pkgs.fish}/bin/fish -l -c 'exec ${pkgs.zellij}/bin/zellij attach -c scratchpad'

        # open project
        ctrl - p : ls ~/projects/ | ${pkgs.choose-gui}/bin/choose -p "open in vs code" | xargs -I % echo ~/projects/% | xargs /opt/homebrew/bin/code
        ctrl + shift - p : ls ~/projects/ | ${pkgs.choose-gui}/bin/choose -p "open in zed" | xargs -I % echo ~/projects/% | xargs ${pkgs.zed-editor}/bin/zeditor --new

        # load ssh keys from 1password into ssh-agent
        ctrl - g : ${pkgs.fish}/bin/fish -l -c ssh-load

        ctrl - v : yabai -m window --insert south
        ctrl - b : yabai -m window --insert east

        # numpad and number row
        ctrl - 0x53 : yabai -m space --focus 1
        ctrl - 0x54 : yabai -m space --focus 2
        ctrl - 0x55 : yabai -m space --focus 3
        ctrl - 0x56 : yabai -m space --focus 4
        ctrl - 0x57 : yabai -m space --focus 5
        ctrl - 0x58 : yabai -m space --focus 6
        ctrl - 0x59 : yabai -m space --focus 7
        ctrl - 0x5B : yabai -m space --focus 8
        ctrl - 0x5C : yabai -m space --focus 9
        ctrl - 0x52 : yabai -m space --focus 10

        # numpad
        ctrl + shift - 0x53 : yabai -m window --space 1
        ctrl + shift - 0x54 : yabai -m window --space 2
        ctrl + shift - 0x55 : yabai -m window --space 3
        ctrl + shift - 0x56 : yabai -m window --space 4
        ctrl + shift - 0x57 : yabai -m window --space 5
        ctrl + shift - 0x58 : yabai -m window --space 6
        ctrl + shift - 0x59 : yabai -m window --space 7
        ctrl + shift - 0x5B : yabai -m window --space 8
        ctrl + shift - 0x5C : yabai -m window --space 9
        ctrl + shift - 0x52 : yabai -m window --space 10

        # number row + shift have different opcodes
        ctrl + shift - 0x12 : yabai -m window --space 1
        ctrl + shift - 0x13 : yabai -m window --space 2
        ctrl + shift - 0x14 : yabai -m window --space 3
        ctrl + shift - 0x15 : yabai -m window --space 4
        ctrl + shift - 0x17 : yabai -m window --space 5
        ctrl + shift - 0x16 : yabai -m window --space 6
        ctrl + shift - 0x1A : yabai -m window --space 7
        ctrl + shift - 0x1C : yabai -m window --space 8
        ctrl + shift - 0x19 : yabai -m window --space 9
        ctrl + shift - 0x1D : yabai -m window --space 10

        # use '-' key for accessing space 11 which is on separate monitor
        ctrl - 0x1B : yabai -m space --focus 11
        ctrl + shift - 0x1B : yabai -m window --space 11
      '';
    };
  };
}
