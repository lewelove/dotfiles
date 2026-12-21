datamile.order("default", { reads = "album", label = "Default",
  sort = function(a)
    local custom = d.get(a, "tags.custom_albumartist")
    local albumartist = d.get(a, "tags.albumartist")
    local raw = custom or albumartist or ""
    local cleaned = clean_artist(raw)

    local date = d.get(a, "tags.date") or ""
    local album = d.get(a, "tags.album") or ""
    return cleaned:lower(), date, album:lower()
  end,
})

datamile.order("az", { reads = "album", label = "Alphabetical",
  sort = function(a)
    local album = d.get(a, "tags.album") or ""
    return album:lower()
  end,
})

datamile.order("year", { reads = "album", label = "Year",
  sort = function(a)
    local date = d.get(a, "tags.date")
    return date
  end,
})

datamile.order("duration", { reads = "album", label = "Duration",
  sort = function(a)
    local val = d.get(a, "objects.info.duration_milliseconds")
    return tonumber(val) or 0
  end,
})

datamile.order("cover_hash", { reads = "album", label = "Cover Hash",
  sort = function(a) return d.get(a, "images.main.1.address") or "" end,
})

datamile.order("cover_mtime", { reads = "album", label = "Cover Mtime",
  sort = function(a)
    return tonumber(d.get(a, "images.main.1.source.file.mtime")) or 0
  end,
})

datamile.order("chroma", { reads = "album", label = "Chroma",
  sort = function(a)
    local val = d.get(a, "tags.cover_chroma")
    return tonumber(val) or 0
  end,
})

datamile.order("entropy", { reads = "album", label = "Entropy",
  sort = function(a)
    local val = d.get(a, "tags.cover_entropy")
    return tonumber(val) or 0
  end,
})

datamile.order("date_added", { reads = "album", label = "Date Added",
  sort = function(a) return d.get(a, "tags.date_added") or "" end,
})

datamile.order("last_edited", { reads = "album", label = "Last Edited",
  sort = function(a)
    local max_mtime = 0

    -- The album root is a directory, so the lock stores no mtime for it.
    -- Track nodes are files and each one carries a mtime.
    local tracks = d.get(a, "nodes.track")
    if type(tracks) == "table" then
      for _, t in ipairs(tracks) do
        local mtime = tonumber(d.get(t, "location.mtime")) or 0
        if mtime > max_mtime then max_mtime = mtime end
      end
    end

    return max_mtime
  end,
})

datamile.order("date_added_applemusic", { reads = "album", label = "Date Added",
  sort = function(a)
    return d.get(a, "tags.date_added_applemusic") or ""
  end,
})

datamile.order("date_added_foobar", { reads = "album", label = "Date Added",
  sort = function(a)
    return d.get(a, "tags.date_added_foobar") or ""
  end,
})
