-- The values datamile used to ship inside the binary. They live here now so
-- every field in album.lock.json comes from a file you can see and edit.
local function album_value(m, name)
  return d.get(m, "metadata.album", name)
end

local function track_value(m, i, name)
  return d.get(m, "metadata.tracks", i, name)
end

datamile.compile.album.tag("albumartist", function(ctx, m)
  return d.fn.coalesce(album_value(m, "albumartist"), album_value(m, "artist"))
end)

datamile.compile.album.tag("album", function(ctx, m)
  return album_value(m, "album")
end)

datamile.compile.album.tag("date", function(ctx, m)
  return album_value(m, "date")
end)

datamile.compile.track.tag("tracknumber", function(ctx, m, i)
  return track_value(m, i, "tracknumber")
end)

-- Single-disc albums usually leave discnumber out of album.toml, and the
-- compiler has always treated that as disc 1.
datamile.compile.track.tag("discnumber", function(ctx, m, i)
  return track_value(m, i, "discnumber") or 1
end)

datamile.compile.track.tag("title", function(ctx, m, i)
  return track_value(m, i, "title")
end)

datamile.compile.track.tag("artist", function(ctx, m, i)
  return d.fn.coalesce(
    track_value(m, i, "artist"),
    album_value(m, "albumartist"),
    album_value(m, "artist")
  )
end)

-- Album ids name the lock and key the server's in-memory map, so a change here
-- renames every album on the next compile.
datamile.compile.album.id(function(ctx, m)
  local artist = d.fn.coalesce(album_value(m, "albumartist"), album_value(m, "artist"), "Unknown")
  local raw_date = tostring(d.fn.coalesce(album_value(m, "date"), ""))
  local year = raw_date:match("%d%d%d%d") or "Unknown"
  local album = d.fn.coalesce(album_value(m, "album"), "Unknown")

  return string.format("%s - %s - %s", artist, year, album)
end)

-- Colors used to be computed in Rust from theme.toml's [album.colors]. The
-- shader takes `background` as a list, so a lone string becomes a one-color
-- palette.
datamile.compile.album.object("colors", function(ctx, m)
  local colors = d.get(m, "theme.album.colors")
  if not colors then
    return nil
  end

  local background = colors.background
  if type(background) == "string" then
    background = { background }
  end

  if type(background) ~= "table" then
    return nil
  end

  return { background = background, foreground = colors.foreground }
end)

datamile.compile.album.image("main", function(ctx, m)
  local root = ctx.paths.album_root
  local candidates = {
    "cover.png",
    "cover.jpg",
    "cover.jpeg",
    "folder.png",
    "folder.jpg",
    "folder.jpeg",
  }
  local matched = nil

  for _, name in ipairs(candidates) do
    if d.fs.exists(d.fs.joinpath(root, name)) then
      matched = name
      break
    end
  end

  return {
    fit = { "crop", 1080, 1080 },
    filter = "catmullrom",
    sources = matched,
  }
end)
