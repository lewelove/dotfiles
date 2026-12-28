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
  reads = "album.info.total_tracks",
  select = function(tracks)
    return tostring(tracks or 0)
  end,
})

declare.group("total_discs", "Total Discs", {
  reads = "album.info.total_discs",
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
  reads = "album.info.cover_chroma",
  select = function(value)
    if value == nil then return "Unsorted" end
    if value < 0.17 then return "Monochrome"
    elseif value < 21 then return "Bleak"
    elseif value < 45 then return "Standard"
    elseif value < 60 then return "Vivid"
    else return "Saturated" end
  end,
  values = function(observed)
    local present = {}
    for _, value in ipairs(observed) do
      present[value] = true
    end

    local ordered = {}
    for _, value in ipairs({
      "Unsorted",
      "Monochrome",
      "Bleak",
      "Standard",
      "Vivid",
      "Saturated",
    }) do
      if present[value] then
        ordered[#ordered + 1] = value
      end
    end
    return ordered
  end,
})

declare.group("folder", "Folders", {
  reads = "album.tags.path",
  select = function(rel_path)
    return rel_path or "Unknown"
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
  reads = "album.info.my_year",
  select = function(year)
    return year ~= nil and tostring(year) or nil
  end,
})
