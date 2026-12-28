declare.filter("main_library", "Main Library", {
  reads = "album",
  match = function(a)
    local tags = a.tags or {}
    local info = a.info or {}

    if contains(tags.collection, "Vapor Memory") then return false end
    if contains(tags.genre, "Signalwave") or contains(tags.genre, "Vaporwave") then return false end

    return info.virtual ~= true
  end,
})

declare.filter("vapor_memory", "Vapor Memory", {
  reads = "album.tags",
  match = function(tags)
    tags = tags or {}
    return contains(tags.collection, "Vapor Memory") or contains(tags.genre, "Vaporwave")
  end,
})
