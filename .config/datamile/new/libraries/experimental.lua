datamile.library("Experimental", { media = "album",
  filters = { "default", "vapor_memory" },
  groupers = {
    "artist_tree",
  },
  orders = { "default", "cover_mtime" },
  match = function(a) return true end,
})

datamile.order("cover_mtime", { media = "album", label = "Cover Mtime",
  sort = function(a) return d.get(a, "images.main.1.source.file.mtime") end,
})

datamile.grouper("artist_tree", { media = "album", label = "Artist Tree",
  select = function(a)
    local albumartists = d.get(a, "tags.albumartists")
    local albumartist = d.get(a, "tags.albumartist")
    return d.fn.coalesce(albumartists, albumartist, "Unknown")
  end,
})
