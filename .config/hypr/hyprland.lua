-- lewelove's hyprland config --

_G.x = require("presets")

hl.on("hyprland.start", function ()
  hl.exec_cmd("systemctl --user start graphical-session.target")
  hl.dispatch(hl.dsp.focus({ workspace = "name:D" }))
end)

require("visuals")
require("window_rules")

require("keybinds")

require("plugins.meta-workspaces")
require("plugins.dynamic-layout")
require("plugins.focus-on-dnd")

-- IO

hl.monitor({

  output   = "HDMI-A-1",
  mode     = "2560x1440@100",
  position = "0x0",
  scale    = 1,

})

hl.config ({

  input = {
    kb_layout = "us",
    -- sensitivity = -0.0,
    repeat_rate = 42,
    repeat_delay = 200,
    focus_on_close = 2,
  },

  cursor = {
    no_hardware_cursors = false,
    inactive_timeout = 3,
  },

  binds = {
    movefocus_cycles_fullscreen = true,
  },

})
