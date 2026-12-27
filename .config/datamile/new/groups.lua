declare.group("genre", "Genre", {
  reads = "album.tags.genre",
  select = function(genre) return genre or "Unknown" end,
})

declare.group("styles", "Styles", {
  reads = "album.tags.styles",
  select = function(styles) return styles or "Unknown" end,
})

declare.group("year", "Decades & Years", {
  reads = "album.tags.date",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
    return "Unknown"
  end,
})

declare.group("total_tracks", "Total Tracks", {
  reads = "album.objects.info.total_tracks",
  select = function(tracks)
    return tostring(tracks or 0)
  end,
})

declare.group("total_discs", "Total Discs", {
  reads = "album.objects.info.total_discs",
  select = function(discs)
    return tostring(discs or 1)
  end,
})

declare.group("year_added", "Year Added", {
  reads = "album.tags.date_added",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
    return "Unknown"
  end,
})

declare.group("chroma", "Chroma", {
  reads = "album.tags.cover_chroma",
  select = function(raw)
    local val = tonumber(raw) or "Unsorted"
    if val == "Unsorted" then return "Unsorted"
    elseif val < 0.17 then return "Monochrome"
    elseif val < 21 then return "Bleak"
    elseif val < 45 then return "Standard"
    elseif val < 60 then return "Vivid"
    else return "Saturated" end
  end,
  values = {
    "Unsorted",
    "Monochrome",
    "Bleak",
    "Standard",
    "Vivid",
    "Saturated",
  },
})

declare.group("folder", "Folders", {
  reads = "album.tags.path",
  select = function(rel_path)
    if not rel_path or rel_path == "" then return "Unknown" end
    return rel_path
  end,
})

declare.group("year_added_applemusic", "Year Added", {
  reads = "album.tags.date_added_applemusic",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

declare.group("year_added_foobar", "Year Added", {
  reads = "album.tags.date_added_foobar",
  select = function(date)
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

declare.group("artist_tree", "Artist Tree", {
  reads = "album.tags",
  select = function(tags)
    tags = tags or {}
    return d.fn.coalesce(tags.albumartists, tags.albumartist, "Unknown")
  end,
})

declare.group("my_year_grouper", "Year", {
  reads = "album.tags.my_year",
  select = function(year)
    return year
  end,
})
