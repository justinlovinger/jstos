{
  config,
  lib,
  pkgs,
  ...
}:
let
  config' = config;

  osk = "${lib.getExe' wvkbd "wvkbd-deskintl"}";
  oskState = ''$"($env.XDG_RUNTIME_DIR)/osk"'';

  wvkbd = pkgs.wvkbd.overrideAttrs (
    {
      buildFlags ? [ ],
      installFlags ? [ ],
      patches ? [ ],
      ...
    }:
    {
      buildFlags = buildFlags ++ [ "LAYOUT=deskintl" ];
      installFlags = installFlags ++ [ "LAYOUT=deskintl" ];
      patches = patches ++ [
        (pkgs.fetchpatch {
          url = "https://github.com/jjsullivan5196/wvkbd/commit/05e9230a4ce5b2b319ecf711dcb0f29feadc1672.patch";
          hash = "sha256-Myoc5EHCPZiw4hpFTuU1Mr2ybPmUnSwzL8KPHLgWdFk=";
        })
        (builtins.toFile "desktop-layout-without-fn.patch" ''
          diff --git a/layout.deskintl.h b/layout.deskintl.h
          index b8d547e..6cba64f 100644
          --- a/layout.deskintl.h
          +++ b/layout.deskintl.h
          @@ -146,22 +146,6 @@ static struct layout layouts[NumLayouts] = {
            * - layout: layout to switch to when key is pressed
            */
           static struct key keys_full[] = {
          -  {"Esc", "Esc", 1.25, Code, KEY_ESC, .scheme = 1},
          -  {"F1", "F1", 1.0, Code, KEY_F1, .scheme = 1},
          -  {"F2", "F2", 1.0, Code, KEY_F2, .scheme = 1},
          -  {"F3", "F3", 1.0, Code, KEY_F3, .scheme = 1},
          -  {"F4", "F4", 1.0, Code, KEY_F4, .scheme = 1},
          -  {"F5", "F5", 1.0, Code, KEY_F5, .scheme = 1},
          -  {"F6", "F6", 1.0, Code, KEY_F6, .scheme = 1},
          -  {"F7", "F7", 1.0, Code, KEY_F7, .scheme = 1},
          -  {"F8", "F8", 1.0, Code, KEY_F8, .scheme = 1},
          -  {"F9", "F9", 1.0, Code, KEY_F9, .scheme = 1},
          -  {"F10", "F10", 1.0, Code, KEY_F10, .scheme = 1},
          -  {"F11", "F11", 1.0, Code, KEY_F11, .scheme = 1},
          -  {"F12", "F12", 1.0, Code, KEY_F12, .scheme = 1},
          -  {"Del", "Del", 1.25, Code, KEY_DELETE, .scheme = 1},
          -  {"", "", 0.0, EndRow},
          -
             {"`", "~", 1.0, Code, KEY_GRAVE},
             {"1", "!", 1.0, Code, KEY_1},
             {"2", "@", 1.0, Code, KEY_2},
          @@ -195,7 +179,7 @@ static struct key keys_full[] = {
             {"", "", 0.0, EndRow},

             {"Cmp", "Cmp", 1.0, Compose, .scheme = 1},
          -  {"Caps", "Caps", 1.0, Mod, CapsLock, .scheme = 1},
          +  {"Esc", "Esc", 1.0, Code, KEY_ESC, .scheme = 1},
             {"a", "A", 1.0, Code, KEY_A, &layouts[ComposeA]},
             {"s", "S", 1.0, Code, KEY_S, &layouts[ComposeS]},
             {"d", "D", 1.0, Code, KEY_D, &layouts[ComposeD]},
          @@ -240,17 +224,28 @@ static struct key keys_full[] = {
           };

           static struct key keys_special[] = {
          -  {"", "", 13.25, Pad},
          -  {"Ins", "Ins", 1.25, Code, KEY_INSERT, .scheme = 1},
          -  {"", "", 0.0, EndRow},
          -
          -  {"", "", 14.5, Pad},
          +  {"Esc", "Esc", 1.25, Code, KEY_ESC, .scheme = 1},
          +  {"F1", "F1", 1.0, Code, KEY_F1, .scheme = 1},
          +  {"F2", "F2", 1.0, Code, KEY_F2, .scheme = 1},
          +  {"F3", "F3", 1.0, Code, KEY_F3, .scheme = 1},
          +  {"F4", "F4", 1.0, Code, KEY_F4, .scheme = 1},
          +  {"F5", "F5", 1.0, Code, KEY_F5, .scheme = 1},
          +  {"F6", "F6", 1.0, Code, KEY_F6, .scheme = 1},
          +  {"F7", "F7", 1.0, Code, KEY_F7, .scheme = 1},
          +  {"F8", "F8", 1.0, Code, KEY_F8, .scheme = 1},
          +  {"F9", "F9", 1.0, Code, KEY_F9, .scheme = 1},
          +  {"F10", "F10", 1.0, Code, KEY_F10, .scheme = 1},
          +  {"F11", "F11", 1.0, Code, KEY_F11, .scheme = 1},
          +  {"F12", "F12", 1.0, Code, KEY_F12, .scheme = 1},
          +  {"Del", "Del", 1.25, Code, KEY_DELETE, .scheme = 1},
             {"", "", 0.0, EndRow},

          -  {"", "", 14.5, Pad},
          +  {"", "", 13.25, Pad},
          +  {"Ins", "Ins", 1.25, Code, KEY_INSERT, .scheme = 1},
             {"", "", 0.0, EndRow},

          -  {"", "", 14.5, Pad},
          +  {"Caps", "Caps", 1.25, Mod, CapsLock, .scheme = 1},
          +  {"", "", 13.25, Pad},
             {"", "", 0.0, EndRow},

             {"⇧", "⇫", 2.5, Mod, Shift, .scheme = 1},
          @@ -276,22 +271,6 @@ static struct key keys_special[] = {
           };

           static struct key keys_cyrillic[] = {
          -  {"Esc", "Esc", 1.25, Code, KEY_ESC, .scheme = 1},
          -  {"F1", "F1", 1.0, Code, KEY_F1, .scheme = 1},
          -  {"F2", "F2", 1.0, Code, KEY_F2, .scheme = 1},
          -  {"F3", "F3", 1.0, Code, KEY_F3, .scheme = 1},
          -  {"F4", "F4", 1.0, Code, KEY_F4, .scheme = 1},
          -  {"F5", "F5", 1.0, Code, KEY_F5, .scheme = 1},
          -  {"F6", "F6", 1.0, Code, KEY_F6, .scheme = 1},
          -  {"F7", "F7", 1.0, Code, KEY_F7, .scheme = 1},
          -  {"F8", "F8", 1.0, Code, KEY_F8, .scheme = 1},
          -  {"F9", "F9", 1.0, Code, KEY_F9, .scheme = 1},
          -  {"F10", "F10", 1.0, Code, KEY_F10, .scheme = 1},
          -  {"F11", "F11", 1.0, Code, KEY_F11, .scheme = 1},
          -  {"F12", "F12", 1.0, Code, KEY_F12, .scheme = 1},
          -  {"Del", "Del", 1.25, Code, KEY_DELETE, .scheme = 1},
          -  {"", "", 0.0, EndRow},
          -
             {"ё", "Ё", 1.0, Code, KEY_GRAVE},
             {"1", "!", 1.0, Code, KEY_1},
             {"2", "\"", 1.0, Code, KEY_2},
          @@ -325,7 +304,7 @@ static struct key keys_cyrillic[] = {
             {"", "", 0.0, EndRow},

             {"Cmp", "Cmp", 1.0, Compose, .scheme = 1},
          -  {"Caps", "Caps", 1.0, Mod, CapsLock, .scheme = 1},
          +  {"Esc", "Esc", 1.0, Code, KEY_ESC, .scheme = 1},
             {"ф", "Ф", 1.0, Code, KEY_A},
             {"ы", "Ы", 1.0, Code, KEY_S, &layouts[ComposeCyrI]},
             {"в", "В", 1.0, Code, KEY_D},
        '')
      ];
    }
  );
in
{
  jstos.userModules = [
    (
      { config, ... }:
      let
        cfg = config.osk;
      in
      {
        options.osk = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default =
              config.enable && config'.jstos.device.has.regularUsage && !config'.jstos.device.has.keyboard;
            defaultText = lib.literalExpression "config.jstos.users.<name>.enable && config.jstos.device.has.regularUsage && !config.jstos.device.has.keyboard";
            description = ''
              Whether to enable the on-screen-keyboard.
            '';
          };

          binding = lib.mkOption {
            type = lib.types.str;
            default = "None XF86AudioRaiseVolume";
            description = ''
              Binding to toggle OSK.
            '';
          };

          command = lib.mkOption {
            type = lib.types.path;
            readOnly = true;
            default = pkgs.writeScript "toggle-osk.sh" ''
              #!${lib.getExe pkgs.nushell}
              ${lib.getExe' pkgs.coreutils "kill"} -SIGRTMIN (open ${oskState})
            '';
            defaultText = lib.literalExpression "toggle-osk.sh";
            description = ''
              Command to run when the binding is pressed.
            '';
          };

          portrait.height = lib.mkOption {
            type = lib.types.int;
            default = 500;
            example = 600;
            description = ''
              Height of OSK in portrait mode.
            '';
          };
          landscape.height = lib.mkOption {
            type = lib.types.int;
            default = 300;
            example = 350;
            description = ''
              Height of OSK in landscape mode.
            '';
          };

          swipe = {
            enable = lib.mkEnableOption "swipe typing";

            wordList = lib.mkOption {
              type = lib.types.path;
              default = pkgs.runCommandLocal "words.txt" { } ''
                ${lib.getExe' pkgs.coreutils "cut"} -f1 ${
                  pkgs.fetchurl {
                    url = "https://norvig.com/ngrams/count_1w.txt";
                    hash = "sha256-Ud8Vn9PeErIOQDwQj1JultvXI9nKvdXxeVXNwWBZ5pA=";
                  }
                } > $out
              '';
              defaultText = lib.literalExpression "words.txt";
              description = ''
                Word list for SwipeGuess.
              '';
            };
          };
        };

        config.windowManager.bindings = lib.mkIf cfg.enable {
          ${cfg.binding} = {
            normal.command = "spawn ${cfg.command}";
            locked.enable = true;
          };
        };
      }
    )
  ];

  home-manager.users = lib.mapAttrs (
    user: jstos:
    let
      cfg = jstos.osk;
    in
    { config, ... }:
    lib.mkIf cfg.enable {
      systemd.user.services.osk = {
        Unit = {
          Description = "On-Screen-Keyboard Daemon";
          After = [ config.wayland.systemd.target ];
          PartOf = [ config.wayland.systemd.target ];
        };
        Install.WantedBy = [ config.wayland.systemd.target ];
        Service = {
          ExecStart =
            let
              oskCmd = "${osk} --hidden -H ${toString cfg.portrait.height} -L ${toString cfg.landscape.height}";
              completelyTypeWord = pkgs.writeShellApplication {
                name = "completelyTypeWord.sh";
                text = "${pkgs.swipe-guess.src}/completelyTypeWord.sh";
                runtimeInputs = [ pkgs.wtype ];
              };
            in
            if cfg.swipe.enable then
              pkgs.writeShellScript "osk" ''
                ${oskCmd} -O | ${lib.getExe pkgs.swipe-guess} ${cfg.swipe.wordList} | ${lib.getExe completelyTypeWord}
              ''
            else
              oskCmd;
          ExecStartPost = pkgs.writeScript "set-osk-pid" ''
            #!${lib.getExe pkgs.nushell}
            (open $"/sys/fs/cgroup(${lib.getExe' pkgs.systemd "systemctl"} --user show --property=ControlGroup --value osk.service)/cgroup.procs"
                | lines
                | where {|x| (${lib.getExe' pkgs.procps "ps"} --no-headers -o args $x | split row " " | get 0) == ${osk} }
                | get 0
                | save -f ${oskState})
          '';
          Restart = "always";
          StandardOutput = "journal";
        };
      };
    }
  ) config.jstos.users;
}
