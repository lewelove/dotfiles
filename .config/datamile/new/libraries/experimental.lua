datamile.library("experimental", { media = "album",
  filters = { "default", "vapor_memory" },
  groupers = {
    "artist_tree",
  },
  orders = { "default", "cover_mtime" },
  match = function(a) return true end,
})

datamile.grouper("artist_tree", { media = "album", label = "Artist Tree",
  select = function(a)
    local albumartists = d.get(a, "tags.albumartists")
    local albumartist = d.get(a, "tags.albumartist")
    return d.fn.coalesce(albumartists, albumartist, "Unknown")
  end,
})
