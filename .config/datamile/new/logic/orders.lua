datamile.order("default", { reads = "album.tags", label = "Default",
  sort = function(t)
    t = t or {}
    local cleaned = clean_artist(t.custom_albumartist or t.albumartist or "")
    return cleaned:lower(), t.date or "", (t.album or ""):lower()
  end,
})

datamile.order("az", { reads = "album.tags.album", label = "Alphabetical",
  sort = function(album)
    return (album or ""):lower()
  end,
})

datamile.order("year", { reads = "album.tags.date", label = "Year",
  sort = function(date)
    return date
  end,
})

datamile.order("duration", { reads = "album.objects.info.duration_milliseconds", label = "Duration",
  sort = function(ms)
    return tonumber(ms) or 0
  end,
})

datamile.order("cover_hash", { reads = "album.images.main.1.address", label = "Cover Hash",
  sort = function(address) return address or "" end,
})

datamile.order("cover_mtime", { reads = "album.images.main.1.source.file.mtime", label = "Cover Mtime",
  sort = function(mtime)
    return tonumber(mtime) or 0
  end,
})

datamile.order("chroma", { reads = "album.tags.cover_chroma", label = "Chroma",
  sort = function(raw)
    return tonumber(raw) or 0
  end,
})

datamile.order("entropy", { reads = "album.tags.cover_entropy", label = "Entropy",
  sort = function(raw)
    return tonumber(raw) or 0
  end,
})

datamile.order("date_added", { reads = "album.tags.date_added", label = "Date Added",
  sort = function(date) return date or "" end,
})

datamile.order("last_edited", { reads = "album.nodes.track", label = "Last Edited",
  sort = function(tracks)
    local max_mtime = 0

    -- The album lock stores a file mtime on each track node.
    for _, track in ipairs(tracks or {}) do
      local mtime = tonumber(track.location and track.location.mtime) or 0
      if mtime > max_mtime then max_mtime = mtime end
    end

    return max_mtime
  end,
})

datamile.order("date_added_applemusic", { reads = "album.tags.date_added_applemusic", label = "Date Added",
  sort = function(date)
    return date or ""
  end,
})

datamile.order("date_added_foobar", { reads = "album.tags.date_added_foobar", label = "Date Added",
  sort = function(date)
    return date or ""
  end,
})
