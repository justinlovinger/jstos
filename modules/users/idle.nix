{
  config,
  jstos,
  lib,
  pkgs,
  ...
}:
let
  inherit (jstos.pkgs) wayland-pipewire-idle-inhibit;

  config' = config;
in
{
  jstos.userModules = [
    (
      { config, ... }:
      {
        options.idle = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = config.enable && (config'.jstos.device.has.display || !config'.jstos.device.is.server);
            defaultText = lib.literalExpression "config.jstos.users.<name>.enable && (config.jstos.device.has.display || !config.jstos.device.is.server)";
            description = ''
              Whether to enable idle timeouts.
            '';
          };

          displays = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = config'.jstos.device.has.display;
              defaultText = lib.literalExpression "config.jstos.device.has.display";
              description = ''
                Whether to enable blanking displays.
              '';
            };

            timeout = lib.mkOption {
              type = lib.types.int;
              default = 300;
              description = ''
                Idle seconds before display is blanked.
              '';
            };
          };

          lock = {
            # Without an OSK on the lockscreen,
            # users cannot unlock without a physical keyboard.
            enable = lib.mkOption {
              type = lib.types.bool;
              default = config'.jstos.device.has.display && config'.jstos.device.has.keyboard;
              defaultText = lib.literalExpression "config.jstos.device.has.display && config.jstos.device.has.keyboard";
              description = ''
                Whether to enable locking.
              '';
            };

            timeout = lib.mkOption {
              type = lib.types.int;
              default = config.idle.displays.timeout + 15;
              defaultText = lib.literalExpression "config.jstos.users.<name>.idle.displays.timeout + 15";
              description = ''
                Idle seconds before session is locked.
              '';
            };

            afterSuspend = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = ''
                Whether or not to lock if system suspends for `lock.timeout`.
              '';
            };

            command = lib.mkOption {
              type = lib.types.str;
              default =
                with config.colors.hexWithoutHash;
                lib.concatStringsSep " " [
                  "${lib.getExe pkgs.swaylock}"

                  "--indicator-radius 100"

                  "--color ${bg.normal}"

                  "--key-hl-color ${fg.normal}"
                  "--bs-hl-color ${fg.normal}"
                  "--caps-lock-key-hl-color ${fg.yellow}"
                  "--caps-lock-bs-hl-color ${fg.yellow}"

                  "--inside-color ${bg.normal}"
                  "--inside-clear-color ${bg.normal}"
                  "--inside-caps-lock-color ${bg.normal}"
                  "--inside-ver-color ${bg.normal}"
                  "--inside-wrong-color ${bg.normal}"

                  "--layout-bg-color ${bg.normal}"
                  "--layout-border-color ${fg.normal}"
                  "--layout-text-color ${fg.normal}"

                  "--line-color ${fg.normal}"
                  "--line-clear-color ${fg.normal}"
                  "--line-caps-lock-color ${fg.yellow}"
                  "--line-ver-color ${fg.blue}"
                  "--line-wrong-color ${fg.red}"

                  "--ring-color ${bg.normal}"
                  "--ring-clear-color ${bg.normal}"
                  "--ring-caps-lock-color ${bg.normal}"
                  "--ring-ver-color ${fg.blue}"
                  "--ring-wrong-color ${fg.red}"

                  "--separator-color ${bg.normal}"

                  "--text-color ${fg.normal}"
                  "--text-clear-color ${fg.normal}"
                  "--text-caps-lock-color ${fg.normal}"
                  "--text-ver-color ${fg.normal}"
                  "--text-wrong-color ${fg.normal}"
                ];
              defaultText = lib.literalExpression "swaylock";
              description = ''
                Command to lock session.

                Note,
                `swaylock` must run without `-f`,
                so post-lock commands wait
                for lock to end.
              '';
            };
          };

          suspend = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = !config'.jstos.device.is.server;
              defaultText = lib.literalExpression "!config.jstos.device.is.server";
              description = ''
                Whether to enable suspending.
              '';
            };

            timeout = lib.mkOption {
              type = lib.types.int;
              default = config.idle.displays.timeout + 30;
              defaultText = lib.literalExpression "config.jstos.users.<name>.idle.displays.timeout + 30";
              description = ''
                Idle seconds before machine suspends.
              '';
            };
          };
        };
      }
    )
  ];

  home-manager.users = lib.mapAttrs (
    user: jstos:
    let
      cfg = jstos.idle;

      lockCommand = "${lib.getExe' pkgs.systemd "systemctl"} --user start lock.service";
      lockScript = pkgs.writeShellScript "lock.sh" ''
        # Reduce screen blank timeout
        # for lockscreen.
        ${lib.getExe pkgs.swayidle} -w \
          timeout 15 '${disableAll lockDisplaysState}' \
          resume '${enableAll lockDisplaysState}' &
        swayidle_pid=$!

        ${cfg.lock.command}
        swaylock_ret=$?

        ${enableAll lockDisplaysState}
        kill $swayidle_pid
        exit $swaylock_ret
      '';

      lockBeforeSuspendScript = pkgs.writeShellScript "lock-before-suspend.sh" ''
        ${lib.getExe' pkgs.coreutils "date"} +%s > "${timestampFile}"
      '';
      lockAfterSuspendScript = pkgs.writeShellScript "lock-after-suspend.sh" ''
        read -r before < "${timestampFile}"
        current=$( ${lib.getExe' pkgs.coreutils "date"} +%s )
        elapsed=$(( current - before ))

        if (( elapsed > ${toString cfg.lock.timeout} )); then
          exec ${lockCommand}
        fi
      '';
      timestampFile = "$XDG_RUNTIME_DIR/lock-after-suspend-timestamp";

      disableAll =
        state:
        pkgs.writeScript "disable-all" ''
          #!${lib.getExe pkgs.nushell}
          let displays = (${lib.getExe pkgs.way-displays} -y -g | from yaml | get STATE | get HEADS | where CURRENT.ENABLED | get NAME)
          $displays | save -f ${state}
          $displays | each {|o| try { ${lib.getExe pkgs.way-displays} -s DISABLED $"!^($o)$" } } | ignore
          ${
            if jstos.brightnessControl.adaptiveBrightness.enable then
              "${lib.getExe' pkgs.systemd "systemctl"} --user stop adaptive-brightness.service"
            else
              ""
          }
        '';
      enableAll =
        state:
        pkgs.writeScript "enable-all" ''
          #!${lib.getExe pkgs.nushell}
          open ${state} | lines | each {|o| try { ${lib.getExe pkgs.way-displays} -d DISABLED $"!^($o)$" } } | ignore
          rm ${state}
          ${
            if jstos.brightnessControl.adaptiveBrightness.enable then
              "${lib.getExe' pkgs.systemd "systemctl"} --user start adaptive-brightness.service"
            else
              ""
          }
        '';

      displaysState = ''$"($env.XDG_RUNTIME_DIR)/idle-displays"'';
      lockDisplaysState = ''$"($env.XDG_RUNTIME_DIR)/lock-idle-displays"'';
    in
    lib.mkIf cfg.enable (
      lib.mkMerge [
        {
          services.swayidle = {
            enable = true;
          };
          services.wayland-pipewire-idle-inhibit = {
            enable = true;
            package = wayland-pipewire-idle-inhibit.overrideAttrs (
              {
                patches ? [ ],
                ...
              }:
              {
                patches = patches ++ [
                  # Without this patch,
                  # inhibiting doesn't work with displays off.
                  # See <https://github.com/rafaelrc7/wayland-pipewire-idle-inhibit/issues/32>.
                  # Note,
                  # this patch is a temporary fix generated by an LLM
                  # until upstream provides a proper fix.
                  (builtins.toFile "fix-when-no-displays.patch" ''
                    diff --git a/src/idle_inhibitor/logind/mod.rs b/src/idle_inhibitor/logind/mod.rs
                    new file mode 100644
                    index 0000000..0550c88
                    --- /dev/null
                    +++ b/src/idle_inhibitor/logind/mod.rs
                    @@ -0,0 +1,138 @@
                    +use std::error::Error;
                    +
                    +use log::{debug, info};
                    +use zbus::{blocking::Connection, proxy, zvariant::OwnedFd};
                    +
                    +use super::IdleInhibitor;
                    +
                    +#[proxy(
                    +    interface = "org.freedesktop.login1.Manager",
                    +    default_service = "org.freedesktop.login1",
                    +    default_path = "/org/freedesktop/login1"
                    +)]
                    +trait Login1Manager {
                    +    fn Inhibit(&self, what: &str, who: &str, why: &str, mode: &str) -> zbus::Result<OwnedFd>;
                    +}
                    +
                    +#[derive(Debug)]
                    +pub struct LogindIdleInhibitor {
                    +    connection: Connection,
                    +    idle_inhibitor: Option<OwnedFd>,
                    +    sleep_inhibitor: Option<OwnedFd>,
                    +}
                    +
                    +impl LogindIdleInhibitor {
                    +    pub fn new() -> Result<Self, Box<dyn Error>> {
                    +        let connection = Connection::system()?;
                    +
                    +        Ok(Self {
                    +            connection,
                    +            idle_inhibitor: None,
                    +            sleep_inhibitor: None,
                    +        })
                    +    }
                    +
                    +    fn acquire_inhibitor(&self, what: &str) -> Result<OwnedFd, Box<dyn Error>> {
                    +        let proxy = Login1ManagerProxyBlocking::new(&self.connection)?;
                    +
                    +        Ok(proxy.Inhibit(
                    +            what,
                    +            env!("CARGO_PKG_NAME"),
                    +            "Media is being played",
                    +            "block",
                    +        )?)
                    +    }
                    +
                    +    pub fn set_idle_inhibited(&mut self, should_inhibit: bool) -> Result<(), Box<dyn Error>> {
                    +        if should_inhibit {
                    +            if self.idle_inhibitor.is_none() {
                    +                self.idle_inhibitor = Some(self.acquire_inhibitor("idle")?);
                    +                info!(target: "LogindIdleInhibitor::set_idle_inhibited", "Logind idle inhibitor was ENABLED");
                    +            }
                    +        } else if self.idle_inhibitor.take().is_some() {
                    +            info!(target: "LogindIdleInhibitor::set_idle_inhibited", "Logind idle inhibitor was DISABLED");
                    +        }
                    +
                    +        Ok(())
                    +    }
                    +
                    +    pub fn set_sleep_inhibited(&mut self, should_inhibit: bool) -> Result<(), Box<dyn Error>> {
                    +        if should_inhibit {
                    +            if self.sleep_inhibitor.is_none() {
                    +                self.sleep_inhibitor = Some(self.acquire_inhibitor("sleep")?);
                    +                info!(target: "LogindIdleInhibitor::set_sleep_inhibited", "Logind sleep inhibitor was ENABLED");
                    +            }
                    +        } else if self.sleep_inhibitor.take().is_some() {
                    +            info!(target: "LogindIdleInhibitor::set_sleep_inhibited", "Logind sleep inhibitor was DISABLED");
                    +        }
                    +
                    +        Ok(())
                    +    }
                    +}
                    +
                    +impl IdleInhibitor for LogindIdleInhibitor {
                    +    fn inhibit(&mut self) -> Result<(), Box<dyn Error>> {
                    +        self.set_idle_inhibited(true)
                    +    }
                    +
                    +    fn uninhibit(&mut self) -> Result<(), Box<dyn Error>> {
                    +        self.set_idle_inhibited(false)
                    +    }
                    +}
                    +
                    +impl Drop for LogindIdleInhibitor {
                    +    fn drop(&mut self) {
                    +        self.idle_inhibitor = None;
                    +        self.sleep_inhibitor = None;
                    +        debug!(target: "LogindIdleInhibitor::drop", "Logind inhibitors released");
                    +    }
                    +}
                    +
                    +#[cfg(test)]
                    +mod tests {
                    +    use super::*;
                    +    use std::os::fd::OwnedFd as StdOwnedFd;
                    +    use std::os::unix::net::UnixStream;
                    +    use zbus::interface;
                    +
                    +    struct MockLogin1;
                    +
                    +    #[interface(name = "org.freedesktop.login1.Manager")]
                    +    impl MockLogin1 {
                    +        #[zbus(name = "Inhibit")]
                    +        fn inhibit(
                    +            &self,
                    +            _what: &str,
                    +            _who: &str,
                    +            _why: &str,
                    +            _mode: &str,
                    +        ) -> zbus::zvariant::OwnedFd {
                    +            let (stream, _keep_alive) = UnixStream::pair().unwrap();
                    +            let fd: StdOwnedFd = stream.into();
                    +            zbus::zvariant::OwnedFd::from(fd)
                    +        }
                    +    }
                    +
                    +    #[test]
                    +    fn logind_inhibitors_can_be_acquired_and_released() {
                    +        let Ok(address) = std::env::var("DBUS_SESSION_BUS_ADDRESS") else {
                    +            return;
                    +        };
                    +        std::env::set_var("DBUS_SYSTEM_BUS_ADDRESS", &address);
                    +
                    +        let connection = Connection::session().unwrap();
                    +        if connection.request_name("org.freedesktop.login1").is_err() {
                    +            return;
                    +        }
                    +        connection
                    +            .object_server()
                    +            .at("/org/freedesktop/login1", MockLogin1)
                    +            .unwrap();
                    +
                    +        let mut inhibitor = LogindIdleInhibitor::new().unwrap();
                    +        inhibitor.set_idle_inhibited(true).unwrap();
                    +        inhibitor.set_sleep_inhibited(true).unwrap();
                    +        inhibitor.set_sleep_inhibited(false).unwrap();
                    +        inhibitor.set_idle_inhibited(false).unwrap();
                    +    }
                    +}
                    diff --git a/src/idle_inhibitor/mod.rs b/src/idle_inhibitor/mod.rs
                    index e32dda1..3dcfe2e 100644
                    --- a/src/idle_inhibitor/mod.rs
                    +++ b/src/idle_inhibitor/mod.rs
                    @@ -18,6 +18,7 @@ use std::error::Error;

                     pub mod dbus;
                     pub mod dry;
                    +pub mod logind;
                     pub mod wayland;

                     pub trait IdleInhibitor {
                    diff --git a/src/idle_inhibitor/wayland/mod.rs b/src/idle_inhibitor/wayland/mod.rs
                    index 96eb2a4..3ced4f6 100644
                    --- a/src/idle_inhibitor/wayland/mod.rs
                    +++ b/src/idle_inhibitor/wayland/mod.rs
                    @@ -52,7 +52,7 @@ use wayland_protocols_wlr::layer_shell::v1::client::{
                         zwlr_layer_surface_v1::{self, ZwlrLayerSurfaceV1},
                     };

                    -use super::IdleInhibitor;
                    +use super::{logind::LogindIdleInhibitor, IdleInhibitor};

                     // Structs

                    @@ -68,6 +68,7 @@ pub struct WaylandIdleInhibitor {
                         idle_inhibit_manager: ZwpIdleInhibitManagerV1,
                         outputs: HashMap<u32, Output>, // The u32 key represents a proxy name, the ID used by Wayland

                    +    logind: Option<LogindIdleInhibitor>,
                         is_idle_inhibited: bool,
                     }

                    @@ -84,6 +85,7 @@ struct Surface {
                         wl_surface: WlSurface,
                         wlr_layer_surface: ZwlrLayerSurfaceV1,
                         idle_inhibitor: Option<SurfaceIdleInhibitor>,
                    +    configured: bool,
                     }

                     /// Wrapper around the [ZwpIdleInhibitorV1] type for the implemenation of the [Drop] trait
                    @@ -124,6 +126,14 @@ impl WaylandIdleInhibitor {
                                 })
                                 .collect();

                    +        let logind = match LogindIdleInhibitor::new() {
                    +            Ok(logind) => Some(logind),
                    +            Err(error) => {
                    +                log::warn!(target: "WaylandIdleInhibitor::new", "Could not connect to systemd-logind, idle will not be inhibited when there are no displays: {error}");
                    +                None
                    +            }
                    +        };
                    +
                             let mut obj = Self {
                                 compositor,
                                 qhandle,
                    @@ -131,6 +141,7 @@ impl WaylandIdleInhibitor {
                                 wlr_layer_shell,
                                 idle_inhibit_manager,
                                 outputs,
                    +            logind,
                                 is_idle_inhibited: false,
                             };
                             obj.init_missing_surfaces();
                    @@ -140,6 +151,42 @@ impl WaylandIdleInhibitor {
                             Ok((obj, event_queue))
                         }

                    +    fn update_logind_inhibitors(&mut self) {
                    +        let has_surface = self.outputs.values().any(|output| {
                    +            output
                    +                .surface
                    +                .as_ref()
                    +                .is_some_and(|surface| surface.configured)
                    +        });
                    +        let is_idle_inhibited = self.is_idle_inhibited;
                    +
                    +        let Some(logind) = self.logind.as_mut() else {
                    +            return;
                    +        };
                    +
                    +        if !is_idle_inhibited {
                    +            if let Err(error) = logind.set_sleep_inhibited(false) {
                    +                log::warn!(target: "WaylandIdleInhibitor::update_logind_inhibitors", "{error}");
                    +            }
                    +            if let Err(error) = logind.set_idle_inhibited(false) {
                    +                log::warn!(target: "WaylandIdleInhibitor::update_logind_inhibitors", "{error}");
                    +            }
                    +            return;
                    +        }
                    +
                    +        if let Err(error) = logind.set_idle_inhibited(true) {
                    +            log::warn!(target: "WaylandIdleInhibitor::update_logind_inhibitors", "{error}");
                    +        }
                    +
                    +        if has_surface {
                    +            if let Err(error) = logind.set_sleep_inhibited(false) {
                    +                log::warn!(target: "WaylandIdleInhibitor::update_logind_inhibitors", "{error}");
                    +            }
                    +        } else if let Err(error) = logind.set_sleep_inhibited(true) {
                    +            log::warn!(target: "WaylandIdleInhibitor::update_logind_inhibitors", "Could not inhibit sleep through logind: {error}");
                    +        }
                    +    }
                    +
                         /// Create surfaces for all outputs that do not already have one
                         fn init_missing_surfaces(&mut self) {
                             log::debug!(target: "WaylandIdleInhibitor::init_surfaces", "Initialising missing surfaces");
                    @@ -172,6 +219,8 @@ impl WaylandIdleInhibitor {
                                 output.surface = Some(surface);
                                 log::debug!(target: "WaylandIdleInhibitor::init_surfaces", "Created surface for {}", output.wl_output.id());
                             }
                    +
                    +        self.update_logind_inhibitors();
                         }

                         /// Find an output proxy name (u32) from a related wlr_layer_surface id
                    @@ -201,20 +250,22 @@ impl WaylandIdleInhibitor {

                             if surfaces.is_empty() {
                                 log::debug!(target: "WaylandIdleInhibitor::set_inhibit_idle", "No surfaces loaded");
                    -            return Ok(());
                    -        }
                    +        } else {
                    +            let mut changed_value = false;
                    +            for surface in surfaces {
                    +                changed_value = surface.set_inhibit_idle(
                    +                    inhibit_idle,
                    +                    &self.idle_inhibit_manager,
                    +                    &self.qhandle,
                    +                ) || changed_value;
                    +            }

                    -        let mut changed_value = false;
                    -        for surface in surfaces {
                    -            changed_value =
                    -                surface.set_inhibit_idle(inhibit_idle, &self.idle_inhibit_manager, &self.qhandle)
                    -                    || changed_value;
                    +            if changed_value {
                    +                log::info!(target: "WaylandIdleInhibitor::set_inhibit_idle", "Idle Inhibitor was {}", if inhibit_idle {"ENABLED"} else {"DISABLED"});
                    +            }
                             }

                    -        if changed_value {
                    -            //self.roundtrip()?;
                    -            log::info!(target: "WaylandIdleInhibitor::set_inhibit_idle", "Idle Inhibitor was {}", if inhibit_idle {"ENABLED"} else {"DISABLED"});
                    -        }
                    +        self.update_logind_inhibitors();

                             Ok(())
                         }
                    @@ -263,6 +314,7 @@ impl Surface {
                                 wl_surface,
                                 wlr_layer_surface,
                                 idle_inhibitor: None,
                    +            configured: false,
                             }
                         }

                    @@ -406,18 +458,38 @@ impl Dispatch<ZwlrLayerSurfaceV1, ()> for WaylandIdleInhibitor {
                                         log::debug!(target: "WaylandIdleInhibitor::ZwlrLayerSurfaceV1::Event::Configure", "Output not found");
                                         return;
                                     };
                    -                if let Some(surface) = &state
                    +                let output_id = output_id.to_owned();
                    +
                    +                let Some(surface) = state
                                         .outputs
                    -                    .get(output_id)
                    +                    .get(&output_id)
                                         .and_then(|o| o.surface.as_ref())
                    +                else {
                    +                    return;
                    +                };
                    +                surface.wlr_layer_surface.ack_configure(serial);
                    +                if let Err(error) = surface.configure(state, qhandle) {
                    +                    log::error!(target: "WaylandIdleInhibitor::ZwlrLayerSurfaceV1::Event::Configure", "{error}");
                    +                    return;
                    +                }
                    +                log::debug!(target: "WaylandIdleInhibitor::ZwlrLayerSurfaceV1::Event::Configure", "Configured");
                    +
                    +                let was_configured = match state
                    +                    .outputs
                    +                    .get_mut(&output_id)
                    +                    .and_then(|o| o.surface.as_mut())
                                     {
                    -                    surface.wlr_layer_surface.ack_configure(serial);
                    -                    if let Err(error) = surface.configure(state, qhandle) {
                    -                        log::error!(target: "WaylandIdleInhibitor::ZwlrLayerSurfaceV1::Event::Configure", "{error}");
                    -                        return;
                    +                    Some(surface) => {
                    +                        let was_configured = surface.configured;
                    +                        surface.configured = true;
                    +                        was_configured
                                         }
                    -                    log::debug!(target: "WaylandIdleInhibitor::ZwlrLayerSurfaceV1::Event::Configure", "Configured");
                    +                    None => return,
                                     };
                    +
                    +                if !was_configured {
                    +                    state.update_logind_inhibitors();
                    +                }
                                 }

                                 zwlr_layer_surface_v1::Event::Closed => {
                    @@ -429,6 +501,7 @@ impl Dispatch<ZwlrLayerSurfaceV1, ()> for WaylandIdleInhibitor {
                                         return;
                                     };
                                     output.surface = None;
                    +                state.update_logind_inhibitors();
                                 }

                                 _ => {}
                    @@ -464,6 +537,7 @@ impl Dispatch<WlRegistry, GlobalListContents> for WaylandIdleInhibitor {
                                     log::trace!(target: "WaylandIdleInhibitor::WlRegistry::Event::Global", "Removed {name}");
                                     if state.outputs.remove(&name).is_some() {
                                         log::debug!(target: "WaylandIdleInhibitor::WlRegistry::Event::GlobalRemove", "Removed output {name}");
                    +                    state.update_logind_inhibitors();
                                     }
                                 }
                                 _ => {}
                  '')
                ];
              }
            );
          };
        }

        (lib.mkIf cfg.displays.enable {
          services.swayidle.timeouts = [
            {
              timeout = cfg.displays.timeout;
              command = builtins.toString (disableAll displaysState);
              resumeCommand = builtins.toString (enableAll displaysState);
            }
          ];
        })

        (lib.mkIf cfg.lock.enable (
          lib.mkMerge [
            {
              services.swayidle = {
                events = [
                  {
                    event = "lock";
                    command = lockCommand;
                  }
                ];
                timeouts = [
                  {
                    timeout = cfg.lock.timeout;
                    command = lockCommand;
                  }
                ];
              };

              systemd.user.services.lock = {
                Unit = {
                  Description = "lock user session";
                  StartLimitIntervalSec = 0;
                };
                Service = {
                  ExecStart = toString lockScript;
                  Restart = "on-failure";
                };
              };
            }

            (lib.mkIf cfg.lock.afterSuspend {
              services.swayidle.events = [
                {
                  event = "before-sleep";
                  command = builtins.toString lockBeforeSuspendScript;
                }
                {
                  event = "after-resume";
                  command = builtins.toString lockAfterSuspendScript;
                }
              ];
            })
          ]
        ))

        (lib.mkIf cfg.suspend.enable {
          services.swayidle.timeouts = [
            {
              timeout = cfg.suspend.timeout;
              command = "${lib.getExe' pkgs.systemd "systemctl"} --user start suspend";
              resumeCommand = "${lib.getExe' pkgs.systemd "systemctl"} --user stop suspend";
            }
          ];

          systemd.user.services.suspend = {
            Unit.Description = "suspend";
            Service = {
              ExecStart = pkgs.writeScript "suspend" ''
                #!${lib.getExe pkgs.nushell}
                loop {
                  try { ${lib.getExe' pkgs.systemd "systemctl"} suspend }
                  sleep 1min
                }
              '';
            };
          };
        })
      ]
    )
  ) config.jstos.users;
}
