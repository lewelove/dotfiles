datamile.order("default", { media = "album", label = "Default",
  sort = function(a)
    local custom = d.get(a, "tags.custom_albumartist")
    local albumartist = d.get(a, "tags.albumartist")
    local raw = custom or albumartist or ""
    local cleaned = clean_artist(raw)

    local date = d.get(a, "tags.date") or ""
    local album = d.get(a, "tags.album") or ""
    return { cleaned:lower(), date, album:lower() }
  end,
})

datamile.order("az", { media = "album", label = "Alphabetical",
  sort = function(a)
    local album = d.get(a, "tags.album") or ""
    return album:lower()
  end,
})

datamile.order("year", { media = "album", label = "Year",
  reverse = true,
  sort = function(a)
    local date = d.get(a, "tags.date")
    return date
  end,
})

datamile.order("duration", { media = "album", label = "Duration",
  -- reverse = true,
  sort = function(a)
    local val = d.get(a, "objects.info.duration_milliseconds")
    return tonumber(val) or 0
  end,
})

datamile.order("cover_hash", { media = "album", label = "Cover Hash",
  sort = function(a) return d.get(a, "images.main.1.address") or "" end,
})

datamile.order("cover_mtime", { media = "album", label = "Cover Mtime",
  sort = function(a)
    return tonumber(d.get(a, "images.main.1.source.file.mtime")) or 0
  end,
})

-- datamile.order("random", { media = "album", label = "Random",
--   sort = function(a) return "0" end,
-- })

datamile.order("chroma", { media = "album", label = "Chroma",
  reverse = true,
  sort = function(a)
    local val = d.get(a, "tags.cover_chroma")
    return tonumber(val) or 0
  end,
})

datamile.order("entropy", { media = "album", label = "Entropy",
  reverse = true,
  sort = function(a)
    local val = d.get(a, "tags.cover_entropy")
    return tonumber(val) or 0
  end,
})

datamile.order("date_added", { media = "album", label = "Date Added",
  reverse = true,
  sort = function(a) return d.get(a, "tags.date_added") or "" end,
})

datamile.order("last_edited", { media = "album", label = "Last Edited",
  reverse = true,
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
