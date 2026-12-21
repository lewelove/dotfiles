datamile.grouper("genre", { reads = "album", label = "Genre",
  select = function(a) return d.get(a, "tags.genre") or "Unknown" end,
})

datamile.grouper("styles", { reads = "album", label = "Styles",
  select = function(a) return d.get(a, "tags.styles") or "Unknown" end,
})

datamile.grouper("year", { reads = "album", label = "Decades & Years",
  select = function(a)
    local date = d.get(a, "tags.date")
    if date and #date >= 4 then return date:sub(1, 4) end
    return "Unknown"
  end,
})

datamile.grouper("total_tracks", { reads = "album", label = "Total Tracks",
  select = function(a)
    local tracks = d.get(a, "objects.info.total_tracks") or 0
    return tostring(tracks)
  end,
})

datamile.grouper("total_discs", { reads = "album", label = "Total Discs",
  select = function(a)
    local discs = d.get(a, "objects.info.total_discs") or 1
    return tostring(discs)
  end,
})

datamile.grouper("year_added", { reads = "album", label = "Year Added",
  select = function(a)
    local date = d.get(a, "tags.date_added")
    if date and #date >= 4 then return date:sub(1, 4) end
    return "Unknown"
  end,
})

datamile.grouper("chroma", { reads = "album", label = "Chroma",
  groups = function(groups)
    local reversed = {}
    for index = #groups, 1, -1 do
      table.insert(reversed, groups[index])
    end
    return reversed
  end,
  select = function(a)
    local raw = d.get(a, "tags.cover_chroma")
    local val = tonumber(raw) or 0
    if val < 0.17 then return "Monochrome"
    elseif val < 21 then return "Bleak"
    elseif val < 45 then return "Standard"
    elseif val < 60 then return "Vivid"
    else return "Saturated" end
  end,
})

datamile.grouper("folder", { reads = "album", label = "Folders",
  select = function(a)
    local rel_path = d.get(a, "tags.path")
    if not rel_path or rel_path == "" then return "Unknown" end
    return rel_path
  end,
})

datamile.grouper("year_added_applemusic", { reads = "album", label = "Year Added",
  select = function(a)
    local date = d.get(a, "tags.date_added_applemusic")
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

datamile.grouper("year_added_foobar", { reads = "album", label = "Year Added",
  select = function(a)
    local date = d.get(a, "tags.date_added_foobar")
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

datamile.grouper("artist_tree", { reads = "album", label = "Artist Tree",
  select = function(a)
    local albumartists = d.get(a, "tags.albumartists")
    local albumartist = d.get(a, "tags.albumartist")
    return d.fn.coalesce(albumartists, albumartist, "Unknown")
  end,
})

datamile.grouper("my_year_grouper", { reads = "album", label = "Year",
  select = function(a)
    return d.get(a, "tags.my_year")
  end,
})
