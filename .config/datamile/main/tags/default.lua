datamile.compile.album.tag("albumartists", function(ctx, m)
  return d.get(m, "metadata.album.albumartists")
end)

datamile.compile.album.tag("media", function(ctx, m)
  return d.get(m, "metadata.album.media")
end)

datamile.compile.album.tag("collection", function(ctx, m)
  return d.get(m, "metadata.album.collection")
end)

datamile.compile.album.tag("shelves", function(ctx, m)
  return d.get(m, "metadata.album.shelves")
end)

datamile.compile.album.tag("my_year", function(ctx, m)
  return d.get(m, "metadata.album.my_year")
end)

datamile.compile.album.tag("replaygain_album_gain", function(ctx, m)
  return d.get(m, "metadata.album.replaygain_album_gain")
end)

datamile.compile.album.tag("genre", function(ctx, m)
  local genre = d.get(m, "metadata.album.genre")
  return d.fn.coalesce(genre, { "Unknown" })
end)

datamile.compile.album.tag("styles", function(ctx, m)
  local root = d.get(ctx, "paths.album_root")
  local discogs = root and d.fs.read_json(root .. "/Info/discogs_master.json")
  return d.get(discogs, "styles")
end)

datamile.compile.album.tag("comment", function(ctx, m)
  local country = d.get(m, "metadata.album.country") or ""
  local label = d.get(m, "metadata.album.label") or ""
  local cat = d.get(m, "metadata.album.catalognumber") or ""

  if country ~= "" or label ~= "" or cat ~= "" then
    local date = d.get(m, "metadata.album.release_date")
    local year = date and date:sub(1, 4) or ""
    local parts = {}
    if year ~= "" then table.insert(parts, year) end
    if country ~= "" then table.insert(parts, country) end
    if label ~= "" then table.insert(parts, label) end
    if cat ~= "" then table.insert(parts, cat) end
    return table.concat(parts, " ")
  end

  local c = d.get(m, "metadata.album.comment")
  return d.fn.type_check(c, "string")
end)

datamile.compile.album.tag("custom_albumartist", function(ctx, m)
  local custom = d.get(m, "metadata.album.custom_albumartist")
  local artistartist = d.get(m, "metadata.album.artistartist")
  local albumartist = d.get(m, "metadata.album.albumartist")
  return d.fn.coalesce(custom, artistartist, albumartist)
end)

datamile.compile.album.tag("cover_chroma", function(ctx, m)
  local root = d.get(ctx, "paths.album_root")
  local metrics = root and d.fs.read_json(root .. "/Info/cover_metrics.json")
  return d.get(metrics, "chroma")
end)

datamile.compile.album.tag("cover_entropy", function(ctx, m)
  local root = d.get(ctx, "paths.album_root")
  local metrics = root and d.fs.read_json(root .. "/Info/cover_metrics.json")
  return d.get(metrics, "entropy")
end)

datamile.compile.album.tag("path", function(ctx, m)
  return ctx.paths.rel_path
end)

datamile.compile.tracks.tag("ctdbid", function(ctx, m, i)
  local val = d.get(m, "metadata.tracks", i, "ctdbid")
  return d.fn.type_check(val, "string")
end)

datamile.compile.tracks.tag("instrumental", function(ctx, m, i)
  local val = d.get(m, "metadata.tracks", i, "instrumental")
  return d.fn.type_check(val, "boolean")
end)

datamile.compile.tracks.tag("replaygain_track_gain", function(ctx, m, i)
  local val = d.get(m, "metadata.tracks", i, "replaygain_track_gain")
  return d.fn.type_check(val, "string")
end)

datamile.compile.tracks.object("embedded", function(ctx, m, i)
  return d.get(ctx, "tracks", i, "embedded")
end)
