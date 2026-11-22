require("helpers")

require("defaults")

require("tags.default")
require("tags.date_added")
require("tags.id")
require("tags.verified")
require("tags.lyrics")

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
  storage = {
    music_directory = "/run/media/lewelove/1000xhome/backup-everything/FB2K/Library Historyfied!/",
  },
  server = {
    port = 8000,
  },
  manifest = {
    audio_extensions = { "flac" },
  },
  compiler = {
    manifests = { "id", "history" },
  },
})
