datamile.filter("default", { reads = "album", label = "Default",
  match = function(_) return true end,
})

datamile.filter("main_library", { reads = "album", label = "Main Library",
  match = function(a)
    local tags = a.tags or {}
    local info = a.objects and a.objects.info or {}

    if contains(tags.collection, "Vapor Memory") then return false end
    if contains(tags.genre, "Signalwave") or contains(tags.genre, "Vaporwave") then return false end

    return info.virtual ~= true
  end,
})

datamile.filter("vapor_memory", { reads = "album.tags", label = "Vapor Memory",
  match = function(tags)
    tags = tags or {}
    return contains(tags.collection, "Vapor Memory") or contains(tags.genre, "Vaporwave")
  end,
})
