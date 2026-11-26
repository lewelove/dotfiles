require("helpers")

require("album")

require("logic.filters")
require("logic.orders")
require("logic.groupers")

require("libraries.default")
require("libraries.apple_music")
require("libraries.foobar")
require("libraries.my_year")

require("libraries.experimental")

require("cabinets.collections")

require("interfaces")

require("actions")

datamile.config({
  mpd = {
    host = "127.0.0.1",
    port = 6600,
    music_directory = library_root(),
  },
  server = {
    port = 8000,
  },
})
