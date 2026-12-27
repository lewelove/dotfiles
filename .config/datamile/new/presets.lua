-- Presets carry ready-made predicates, sequences, and child option lists for
-- the client.

-- Library: all_albums
declare.library("all_albums", "All Albums", {
  predicate = { media = "album" },
  sequence = { order = "default" },
  presets = {
    { "filter", "main_library" },
    { "filter", "vapor_memory" },
    { "group", "genre" },
    { "group", "styles" },
    { "group", "artist_tree" },
    { "group", "year" },
    { "group", "folder" },
    { "group", "total_discs" },
    { "group", "total_tracks" },
    { "group", "year_added" },
    { "group", "chroma" },
    { "order", "default" },
    { "order", "az" },
    { "order", "year" },
    { "order", "date_added" },
    { "order", "duration" },
    { "order", "cover_hash" },
    { "order", "cover_mtime" },
    { "order", "chroma" },
    { "order", "entropy" },
    { "order", "last_edited" },
  },
})

-- Library: apple_music
d.filter("apple_music_scope", {
  reads = "album.tags.date_added_applemusic",
  match = function(date)
    return date ~= nil
  end,
})
declare.library("apple_music", "Apple Music", {
  predicate = { filter = "apple_music_scope" },
  sequence = { order = "date_added_applemusic", reverse = true },
  presets = {
    { "group", "year_added_applemusic" },
    { "group", "genre" },
    { "order", "date_added_applemusic" },
    { "order", "default" },
    { "order", "az" },
    { "order", "year" },
  },
})

-- Library: foobar
d.filter("foobar_scope", {
  reads = "album.tags.date_added_foobar",
  match = function(date)
    return date ~= nil
  end,
})
declare.library("foobar", "Foobar2000", {
  predicate = { filter = "foobar_scope" },
  sequence = { order = "date_added_foobar", reverse = true },
  presets = {
    { "group", "year_added_foobar" },
    { "order", "date_added_foobar" },
  },
})

-- Library: my_year
d.filter("my_year_scope", {
  reads = "album.tags.my_year",
  match = function(year)
    return year ~= nil
  end,
})
declare.library("my_year", "My Year", {
  predicate = { filter = "my_year_scope" },
  sequence = { order = "default" },
  presets = {
    { "group", "my_year_grouper" },
    { "order", "default" },
    { "order", "date_added" },
  },
})

-- Shelf: added_this_year
d.filter("added_this_year_scope", {
  reads = "album.tags.date_added",
  match = function(date)
    return date and date:sub(1, 4) == os.date("%Y")
  end,
})
declare.shelf("added_this_year", "Added This Year", {
  predicate = { filter = "added_this_year_scope" },
  sequence = { order = "date_added", reverse = true },
})

-- Shelf: added_this_year_real
declare.shelf("added_this_year_real", "Added This Year Non-Virtual", {
  predicate = {
    ["and"] = {
      { filter = "added_this_year_scope" },
      { ["not"] = { filter = "virtual_scope" } },
    },
  },
  sequence = { order = "date_added", reverse = true },
})

-- Shelf: hauntology
d.filter("hauntology_scope", {
  reads = "album.tags.albumartist",
  match = function(artist)
    return artist == "The Caretaker"
        or artist == "Leyland Kirby"
  end,
})
d.order("hauntology_order", {
  reads = "album.tags.album",
  sort = function(album)
    return album
  end,
})
declare.shelf("hauntology", "Hauntology & Lost Futures", {
  predicate = { filter = "hauntology_scope" },
  sequence = { order = "hauntology_order" },
})

-- Shelf: ambient50
local ambient50 = d.tbl.invert(d.fs.read_lines(
  d.fs.joinpath(REGISTRY.config_dir, "shelves/Ambient50.txt")
))
d.filter("ambient50_scope", {
  reads = "album.tags.path",
  match = function(id)
    return id ~= nil and ambient50[id] ~= nil
  end,
})
d.order("ambient50_order", {
  reads = "album.tags.path",
  sort = function(id)
    if id == nil then return nil end
    return ambient50[id]
  end,
})
declare.shelf("ambient50", "Ambient 50", {
  predicate = { filter = "ambient50_scope" },
  sequence = { order = "ambient50_order" },
})

-- Shelf: virtual
d.filter("virtual_scope", {
  reads = "album.objects.info.virtual",
  match = function(virtual)
    return virtual == true
  end,
})
declare.shelf("virtual", "Virtual Albums", {
  predicate = { filter = "virtual_scope" },
  sequence = { order = "date_added", reverse = true },
})

-- Shelf: signalwave
d.filter("signalwave_scope", {
  reads = "album.tags.genre",
  match = function(genre)
    return contains(genre, "Signalwave")
  end,
})
d.order("signalwave_order", {
  reads = "album.tags.albumartist",
  sort = function(artist)
    return artist
  end,
})
declare.shelf("signalwave", "Signalwave", {
  predicate = { filter = "signalwave_scope" },
  sequence = { order = "signalwave_order" },
})

-- Cabinet: main
declare.cabinet("main", "Main Cabinet", {
  presets = {
    { "shelf", "added_this_year" },
    { "shelf", "added_this_year_real" },
    { "shelf", "hauntology" },
    { "shelf", "ambient50" },
    { "shelf", "virtual" },
    { "shelf", "signalwave" },
    { "order", "az" },
    { "order", "year" },
    { "order", "date_added" },
  },
})
