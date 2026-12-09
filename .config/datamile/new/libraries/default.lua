datamile.library( "all_albums", { media = "album", label = "All Albums",
  filters = {
    "main_library",
    "vapor_memory",
  },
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
  match = function(a)
    return true
  end
})
