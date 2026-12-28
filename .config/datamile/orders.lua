declare.order("default", "Default", {
  reads = "album.tags",
  sort = function(t)
    t = t or {}
    local cleaned = clean_artist(t.custom_albumartist or t.albumartist or "")
    return cleaned:lower(), t.date or "", (t.album or ""):lower()
  end,
})

declare.order("az", "Alphabetical", {
  reads = "album.tags.album",
  sort = function(album)
    return (album or ""):lower()
  end,
})

declare.order("year", "Year", {
  reads = "album.tags.date",
  sort = function(date)
    return date
  end,
})

declare.order("duration", "Duration", {
  reads = "album.info.duration_ms",
  sort = function(ms)
    return ms
  end,
})

declare.order("cover_hash", "Cover Hash", {
  reads = "album.images.main.1.address",
  sort = function(address) return address or "" end,
})

declare.order("cover_mtime", "Cover Mtime", {
  reads = "album.images.main.1.source.file.mtime",
  sort = function(mtime)
    return mtime or 0
  end,
})

declare.order("chroma", "Chroma", {
  reads = "album.info.cover_chroma",
  sort = function(value)
    return value
  end,
})

declare.order("entropy", "Entropy", {
  reads = "album.info.cover_entropy",
  sort = function(value)
    return value
  end,
})

declare.order("date_added", "Date Added", {
  reads = "album.tags.date_added",
  sort = function(date) return date or "" end,
})

declare.order("last_edited", "Last Edited", {
  reads = "album.nodes.track",
  sort = function(tracks)
    local max_mtime = 0

    -- The album lock stores a file mtime on each track node.
    for _, track in ipairs(tracks or {}) do
      local mtime = track.location and track.location.mtime or 0
      if mtime > max_mtime then max_mtime = mtime end
    end

    return max_mtime
  end,
})

declare.order("date_added_applemusic", "Date Added", {
  reads = "album.tags.date_added_applemusic",
  sort = function(date)
    return date or ""
  end,
})

declare.order("date_added_foobar", "Date Added", {
  reads = "album.tags.date_added_foobar",
  sort = function(date)
    return date or ""
  end,
})
