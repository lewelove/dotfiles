-- Presets replace the old libraries, shelves, and cabinet. A removed match
-- becomes a one-use Filter and a removed sort becomes a one-use Order next to
-- the Preset that uses them. The one-use units stay out of the Preset option
-- lists, which keep the same names the old views offered.

-- Library: all_albums
datamile.filter("all_albums_scope", { reads = "album",
  match = function(a) return true end,
})
datamile.preset({ "library", "all_albums" }, {
  label = "All Albums",
  set = { filter = "all_albums_scope" },
  sequence = { order = "default" },
  filters = { "main_library", "vapor_memory" },
  groupers = {
    "genre",
    "styles",
    "artist_tree",
    "year",
    "folder",
    "total_discs",
    "total_tracks",
    "year_added",
    "chroma",
  },
  orders = {
    "default",
    "az",
    "year",
    "date_added",
    "duration",
    "cover_hash",
    "cover_mtime",
    "chroma",
    "entropy",
    "last_edited",
  },
})

-- Library: apple_music
datamile.filter("apple_music_scope", { reads = "album",
  match = function(a)
    return d.get(a, "tags.date_added_applemusic") ~= nil
  end,
})
datamile.preset({ "library", "apple_music" }, {
  label = "Apple Music",
  set = { filter = "apple_music_scope" },
  sequence = { order = "date_added_applemusic", reverse = true },
  groupers = {
    "year_added_applemusic",
    "genre",
  },
  orders = {
    "date_added_applemusic",
    "default",
    "az",
    "year",
  },
})

-- Library: foobar
datamile.filter("foobar_scope", { reads = "album",
  match = function(a)
    return d.get(a, "tags.date_added_foobar") ~= nil
  end,
})
datamile.preset({ "library", "foobar" }, {
  label = "Foobar2000",
  set = { filter = "foobar_scope" },
  sequence = { order = "date_added_foobar", reverse = true },
  groupers = {
    "year_added_foobar",
  },
  orders = {
    "date_added_foobar",
  },
})

-- Library: my_year
datamile.filter("my_year_scope", { reads = "album",
  match = function(a)
    return d.get(a, "tags.my_year") ~= nil
  end,
})
datamile.preset({ "library", "my_year" }, {
  label = "My Year",
  set = { filter = "my_year_scope" },
  sequence = { order = "default" },
  groupers = {
    "my_year_grouper",
  },
  orders = {
    "default",
    "date_added",
  },
})

-- Library: experimental
datamile.filter("experimental_scope", { reads = "album",
  match = function(a) return true end,
})
datamile.preset({ "library", "experimental" }, {
  set = { filter = "experimental_scope" },
  sequence = { order = "default" },
  filters = { "default", "vapor_memory" },
  groupers = {
    "artist_tree",
  },
  orders = { "default", "cover_mtime" },
})

-- Shelf: added_this_year
datamile.filter("added_this_year_scope", { reads = "album",
  match = function(a)
    local date = d.get(a, "tags.date_added")
    return date and date:sub(1, 4) == os.date("%Y")
  end,
})
datamile.order("added_this_year_order", { reads = "album",
  sort = function(a)
    return d.get(a, "tags.date_added") or ""
  end,
})
datamile.preset({ "shelf", "added_this_year" }, {
  label = "Added This Year",
  set = { filter = "added_this_year_scope" },
  sequence = { order = "added_this_year_order", reverse = true },
})

-- Shelf: added_this_year_real
datamile.filter("added_this_year_real_scope", { reads = "album",
  match = function(a)
    local date = d.get(a, "tags.date_added")
    return date and date:sub(1, 4) == os.date("%Y") and d.get(a, "objects.info.virtual") == false
  end,
})
datamile.order("added_this_year_real_order", { reads = "album",
  sort = function(a)
    return d.get(a, "tags.date_added") or ""
  end,
})
datamile.preset({ "shelf", "added_this_year_real" }, {
  label = "Added This Year Non-Virtual",
  set = { filter = "added_this_year_real_scope" },
  sequence = { order = "added_this_year_real_order", reverse = true },
})

-- Shelf: hauntology
datamile.filter("hauntology_scope", { reads = "album",
  match = function(a)
    local artist = d.get(a, "tags.albumartist")
    return artist == "The Caretaker"
        or artist == "Leyland Kirby"
  end,
})
datamile.order("hauntology_order", { reads = "album",
  sort = function(a)
    return d.get(a, "tags.album")
  end,
})
datamile.preset({ "shelf", "hauntology" }, {
  label = "Hauntology & Lost Futures",
  set = { filter = "hauntology_scope" },
  sequence = { order = "hauntology_order" },
})

-- Shelf: ambient50
local ambient50 = d.tbl.invert(d.fs.read_lines(
  d.fs.joinpath(REGISTRY.config_dir, "shelves/Ambient50.txt")
))
datamile.filter("ambient50_scope", { reads = "album",
  match = function(a)
    local id = d.get(a, "tags.path")
    return ambient50[id]
  end,
})
datamile.order("ambient50_order", { reads = "album",
  sort = function(a)
    local id = d.get(a, "tags.path")
    return ambient50[id]
  end,
})
datamile.preset({ "shelf", "ambient50" }, {
  label = "Ambient 50",
  set = { filter = "ambient50_scope" },
  sequence = { order = "ambient50_order" },
})

-- Shelf: virtual
datamile.filter("virtual_scope", { reads = "album",
  match = function(a)
    return d.get(a, "objects.info.virtual") == true
  end,
})
datamile.order("virtual_order", { reads = "album",
  sort = function(a)
    return d.get(a, "tags.date_added") or ""
  end,
})
datamile.preset({ "shelf", "virtual" }, {
  label = "Virtual Albums",
  set = { filter = "virtual_scope" },
  sequence = { order = "virtual_order", reverse = true },
})

-- Shelf: signalwave
datamile.filter("signalwave_scope", { reads = "album",
  match = function(a)
    local genre = d.get(a, "tags.genre")
    return contains(genre, "Signalwave")
  end,
})
datamile.order("signalwave_order", { reads = "album",
  sort = function(a)
    return d.get(a, "tags.albumartist")
  end,
})
datamile.preset({ "shelf", "signalwave" }, {
  label = "Signalwave",
  set = { filter = "signalwave_scope" },
  sequence = { order = "signalwave_order" },
})

-- Cabinet: main
datamile.preset({ "cabinet", "main" }, {
  label = "Main Cabinet",
  orders = {
    "az",
    "year",
    "date_added",
  },
  presets = {
    { "shelf", "added_this_year" },
    { "shelf", "added_this_year_real" },
    { "shelf", "hauntology" },
    { "shelf", "ambient50" },
    { "shelf", "virtual" },
    { "shelf", "signalwave" },
  },
})
