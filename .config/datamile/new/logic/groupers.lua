datamile.grouper("genre", { reads = "album.tags.genre", label = "Genre",
  select = function(genre) return genre or "Unknown" end,
})

datamile.grouper("styles", { reads = "album.tags.styles", label = "Styles",
  select = function(styles) return styles or "Unknown" end,
})

datamile.grouper("year", { reads = "album.tags.date", label = "Decades & Years",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
    return "Unknown"
  end,
})

datamile.grouper("total_tracks", { reads = "album.objects.info.total_tracks", label = "Total Tracks",
  select = function(tracks)
    return tostring(tracks or 0)
  end,
})

datamile.grouper("total_discs", { reads = "album.objects.info.total_discs", label = "Total Discs",
  select = function(discs)
    return tostring(discs or 1)
  end,
})

datamile.grouper("year_added", { reads = "album.tags.date_added", label = "Year Added",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
    return "Unknown"
  end,
})

datamile.grouper("chroma", { reads = "album.tags.cover_chroma", label = "Chroma",
  select = function(raw)
    local val = tonumber(raw) or "Unsorted"
    if val == "Unsorted" then return "Unsorted"
    elseif val < 0.17 then return "Monochrome"
    elseif val < 21 then return "Bleak"
    elseif val < 45 then return "Standard"
    elseif val < 60 then return "Vivid"
    else return "Saturated" end
  end,
  groups = {
    "Unsorted",
    "Monochrome",
    "Bleak",
    "Standard",
    "Vivid",
    "Saturated",
  }
})

datamile.grouper("folder", { reads = "album.tags.path", label = "Folders",
  select = function(rel_path)
    if not rel_path or rel_path == "" then return "Unknown" end
    return rel_path
  end,
})

datamile.grouper("year_added_applemusic", { reads = "album.tags.date_added_applemusic", label = "Year Added",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

datamile.grouper("year_added_foobar", { reads = "album.tags.date_added_foobar", label = "Year Added",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

datamile.grouper("artist_tree", { reads = "album.tags", label = "Artist Tree",
  select = function(tags)
    tags = tags or {}
    return d.fn.coalesce(tags.albumartists, tags.albumartist, "Unknown")
  end,
})

datamile.grouper("my_year_grouper", { reads = "album.tags.my_year", label = "Year",
  select = function(year)
    return year
  end,
})
