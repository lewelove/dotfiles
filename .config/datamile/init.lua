require("helpers")
require("declare")

require("album")

require("filters")
require("groups")
require("orders")

require("presets")

require("interfaces")

require("actions")
require("mpd")

d.config({
  mpd = {
    enabled = true,
    host = "127.0.0.1",
    port = 6600,
    music_directory = library_root(),
  },
  server = {
    port = 8000,
  },
})
