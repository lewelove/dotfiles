datamile.filter("default", { media = "album", label = "Default",
  match = function(a) return true end,
})

datamile.filter("main_library", { media = "album", label = "Main Library",
  match = function(a)
    local coll = d.get(a, "tags.collection")
    if contains(coll, "Vapor Memory") then return false end

    local genre = d.get(a, "tags.genre")
    if contains(genre, "Signalwave") or contains(genre, "Vaporwave") then return false end

    local is_virtual = d.get(a, "objects.info.virtual")
    return is_virtual ~= true
  end,
})

datamile.filter("vapor_memory", { media = "album", label = "Vapor Memory",
  match = function(a)
    local coll = d.get(a, "tags.collection")
    local genre = d.get(a, "tags.genre")
    return contains(coll, "Vapor Memory") or contains(genre, "Vaporwave")
  end,
})
