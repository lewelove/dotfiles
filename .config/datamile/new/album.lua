-- Album root and its track node. The root comes first with every method it
-- owns, then the child node and its methods. Shared helpers live in
-- helpers.lua.

local LIB = library_root()

local album = d.media("album", {
  -- Discovery starts at the mounted library root and keeps every dir that
  -- carries an album manifest or a virtual marker.
  init = LIB,

  select = function(dir)
    return d.fs.roots(dir, { "album.toml", "virtual.toml" }, { prune = true })
  end,

  -- Loads every source the tags, objects, and image below read.
  ctx = function(ctx)
    local meta = d.fs.read_toml(d.fs.joinpath(ctx.path, "album.toml")) or {}
    local virtual = d.fs.read_toml(d.fs.joinpath(ctx.path, "virtual.toml"))
    local history = d.fs.read_toml(d.fs.joinpath(ctx.path, "history.toml"))

    ctx.album = meta.album or {}
    ctx.entries = meta.tracks or {}
    ctx.virtual = virtual ~= nil and d.get(virtual, "album.virtual") == true
    ctx.history = history and history.album or {}
    ctx.theme = d.fs.read_toml(d.fs.joinpath(ctx.path, "theme.toml"))
    ctx.mb = d.fs.read_json(d.fs.joinpath(ctx.path, "Info/musicbrainz_release.json"))
    ctx.metrics = d.fs.read_json(d.fs.joinpath(ctx.path, "Info/cover_metrics.json"))
    ctx.discogs = d.fs.read_json(d.fs.joinpath(ctx.path, "Info/discogs_master.json"))
    ctx.files = audio_files(ctx.path)
    ctx.sorted = sorted_entries(ctx.entries)
    -- Cover image: the first file in natural order among the cover
    -- extensions. `cover.jpg` sorts before `folder.png`, and a folder with no
    -- cover gives `nil`.
    local covers = d.fs.files(ctx.path, {
      ext = { "png", "jpg", "jpeg" },
      paths_only = true,
    })
    ctx.cover = covers[1]
    -- Header only: width, height and format, or nil when there is no cover.
    ctx.cover_info = d.fs.read_image(ctx.cover)
    ctx.date_added = earliest_date(ctx.history)

    -- One disc per distinct discnumber in the manifest; at least one.
    local discs = {}
    for _, entry in ipairs(ctx.sorted) do
      discs[d.str.leading_int(tostring(entry.discnumber or 1)) or 1] = true
    end
    ctx.total_discs = 0
    for _ in pairs(discs) do
      ctx.total_discs = ctx.total_discs + 1
    end
    ctx.total_discs = math.max(ctx.total_discs, 1)

    -- Virtual albums have no audio files, so their duration stays zero.
    ctx.duration = 0
    if not ctx.virtual then
      for _, file in ipairs(ctx.files) do
        ctx.duration = ctx.duration + (d.fs.read_audio(file).physics.duration_ms or 0)
      end
    end
  end,

  -- `Artist - Year - Album`, the stable id clients render.
  id = function(ctx)
    local artist = d.fn.coalesce(ctx.album.albumartist, ctx.album.artist, "Unknown")
    local raw_date = tostring(d.fn.coalesce(ctx.album.date, ""))
    local year = raw_date:match("%d%d%d%d") or "Unknown"
    local name = d.fn.coalesce(ctx.album.album, "Unknown")
    return string.format("%s - %s - %s", artist, year, name)
  end,

  -- The `track` node is registered after this table. The manifest is built
  -- once the whole file has loaded, so the forward reference is safe.
  nodes = { "track" },
})

album.tag("albumartist", function(ctx)
  return d.fn.coalesce(ctx.album.albumartist, ctx.album.artist)
end)

album.tag("album", function(ctx) return ctx.album.album end)

album.tag("date", function(ctx)
  return d.fn.coalesce(ctx.album.date, ctx.album.release_date)
end)

album.tag("albumartists", function(ctx) return ctx.album.albumartists end)

album.tag("media", function(ctx) return ctx.album.media end)

album.tag("collection", function(ctx) return ctx.album.collection end)

album.tag("shelves", function(ctx) return ctx.album.shelves end)

album.tag("my_year", function(ctx) return ctx.album.my_year end)

album.tag("replaygain_album_gain", function(ctx) return ctx.album.replaygain_album_gain end)

album.tag("genre", function(ctx)
  return d.fn.coalesce(ctx.album.genre, { "Unknown" })
end)

album.tag("styles", function(ctx) return ctx.discogs and ctx.discogs.styles end)

album.tag("custom_albumartist", function(ctx)
  return d.fn.coalesce(ctx.album.custom_albumartist, ctx.album.artistartist, ctx.album.albumartist)
end)

album.tag("cover_chroma", function(ctx) return ctx.metrics and ctx.metrics.chroma end)

album.tag("cover_entropy", function(ctx) return ctx.metrics and ctx.metrics.entropy end)

album.tag("path", function(ctx) return d.fs.relpath(LIB, ctx.path) end)

album.tag("musicbrainz_albumid", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "id"), ctx.album.musicbrainz_albumid)
end)

album.tag("musicbrainz_releasegroupid", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "release-group.id"), ctx.album.musicbrainz_releasegroupid)
end)

album.tag("musicbrainz_albumartistid", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "artist-credit.1.artist.id"), ctx.album.musicbrainz_albumartistid)
end)

album.tag("musicbrainz_releasetype", function(ctx)
  local primary = ctx.mb and d.get(ctx.mb, "release-group.primary-type")
  local secondary = ctx.mb and d.get(ctx.mb, "release-group.secondary-types")
  if primary and secondary and #secondary > 0 then
    return primary .. "; " .. table.concat(secondary, "; ")
  end
  return d.fn.coalesce(primary, ctx.album.musicbrainz_releasetype)
end)

album.tag("releasecountry", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "country"), ctx.album.country)
end)

album.tag("label", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "label-info.1.label.name"), ctx.album.label)
end)

album.tag("catalognumber", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "label-info.1.catalog-number"), ctx.album.catalognumber)
end)

-- Free-form comment. When country, label, or catalog exist they are packed
-- into `<year> <country> <label> <catalog>`; otherwise the manifest value wins.
album.tag("comment", function(ctx)
  local country = ctx.album.country or ""
  local label = ctx.album.label or ""
  local catalog = ctx.album.catalognumber or ""

  if country == "" and label == "" and catalog == "" then
    return d.fn.check(ctx.album.comment, "string")
  end

  local date = ctx.album.release_date or ""
  local parts = {}
  if date:sub(1, 4) ~= "" then table.insert(parts, date:sub(1, 4)) end
  if country ~= "" then table.insert(parts, country) end
  if label ~= "" then table.insert(parts, label) end
  if catalog ~= "" then table.insert(parts, catalog) end
  return table.concat(parts, " ")
end)

-- Earliest acquisition date across the history fields.
album.tag("date_added", function(ctx) return ctx.date_added end)

-- Per-source acquisition dates, normalized to datetimes.
for _, key in ipairs({
  "date_added_foobar",
  "date_added_applemusic",
  "date_added_youtube",
  "date_added_datamile",
  "date_added_applemusic_unknown",
  "date_added_datamile_unknown",
}) do
  album.tag(key, function(ctx)
    return d.fn.check(ctx.history[key], "datetime")
  end)
end

album.object("info", function(ctx)
  return {
    virtual = ctx.virtual,
    total_tracks = ctx.virtual and #ctx.entries or #ctx.files,
    total_discs = ctx.total_discs,
    duration_milliseconds = ctx.duration,
    duration_formatted = d.fmt.duration(ctx.duration),
  }
end)

-- Fails the compile when a verified field diverges between metadata and the
-- history snapshot.
album.object("verified", function(ctx)
  for _, field in ipairs({ "albumartist", "album", "date" }) do
    if ctx.history[field] ~= nil
      and ctx.album[field] ~= nil
      and ctx.history[field] ~= ctx.album[field] then
      error(string.format(
        "%s diverged! Metadata: '%s' | History: '%s'",
        field, tostring(ctx.album[field]), tostring(ctx.history[field])
      ))
    end
  end
  return true
end)

-- Cover palette for the interface. `background` is always a list so clients
-- can index it without checking the source shape.
album.object("colors", function(ctx)
  local colors = ctx.theme and d.get(ctx.theme, "album.colors")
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

-- Main cover: a square cropped to the source short edge, never upscaled and
-- never larger than 1440. A cover already that small stays an identity copy.
album.image("main", function(ctx)
  local info = ctx.cover_info
  if not info then
    return nil
  end

  -- local side = 1440
  local side = math.min(info.width, info.height, 1440)

  return {
    edit = { fit = { "crop", side, side }, filter = "catmullrom" },
    sources = ctx.cover,
  }
end)

local tracks = d.node("track", {
  -- Resolves one track: its manifest entry, merged tags, MusicBrainz record,
  -- audio physics, and lyrics file.
  ctx = function(ctx)
    local parent = ctx.parent

    -- A virtual album has no files, so the manifest entry is addressed by
    -- index. Physical albums pair each file with the sorted entry of the same
    -- position.
    if parent.virtual then
      ctx.entry = parent.entries[ctx.item.index] or {}
    else
      for index, file in ipairs(parent.files) do
        if d.fs.relpath(parent.path, file) == ctx.location.path then
          ctx.entry = parent.sorted[index] or {}
          break
        end
      end
    end

    ctx.entry = ctx.entry or {}
    ctx.merged = merge(parent.album, ctx.entry)
    ctx.mb = mb_track(parent.mb, ctx.merged)
    ctx.audio = not parent.virtual and d.fs.read_audio(ctx.path) or nil
    ctx.duration = ctx.audio and ctx.audio.physics.duration_ms or 0
    ctx.lyrics_path = find_lyrics(parent.path, ctx.merged, parent.total_discs)
  end,

  -- Physical albums expose their audio files. Virtual albums expose indices
  -- into the manifest entries, because they have no files on disk.
  select = function(ctx)
    if ctx.virtual then
      local out = {}
      for index in ipairs(ctx.entries) do
        out[index] = { index = index }
      end
      return out
    end
    return ctx.files
  end,
})

tracks.tag("artist", function(ctx)
  local album = ctx.parent.album
  return d.fn.coalesce(ctx.entry.artist, album.albumartist, album.artist)
end)

tracks.tag("title", function(ctx) return ctx.merged.title end)

tracks.tag("instrumental", function(ctx)
  return d.fn.check(ctx.merged.instrumental, "boolean")
end)

tracks.tag("replaygain_track_gain", function(ctx)
  return d.fn.check(ctx.merged.replaygain_track_gain, "string")
end)

tracks.tag("tracknumber", function(ctx)
  local value = ctx.merged.tracknumber
  return value ~= nil and (d.str.leading_int(tostring(value)) or value) or nil
end)

tracks.tag("discnumber", function(ctx)
  local value = ctx.merged.discnumber
  return value ~= nil and (d.str.leading_int(tostring(value)) or value) or nil
end)

tracks.tag("musicbrainz_releasetrackid", function(ctx)
  return d.fn.coalesce(ctx.mb and d.get(ctx.mb, "id"), ctx.merged.musicbrainz_releasetrackid)
end)

tracks.tag("musicbrainz_recordingid", function(ctx)
  return ctx.mb and d.get(ctx.mb, "recording.id")
end)

tracks.tag("musicbrainz_artistid", function(ctx)
  return ctx.mb and d.get(ctx.mb, "artist-credit.1.artist.id")
end)

-- Audio physics for the track. Virtual tracks report zeros and the
-- `virtual` encoding instead of reading a file that does not exist.
tracks.object("info", function(ctx)
  if ctx.parent.virtual then
    return {
      sample_rate = 0,
      bits_per_sample = 0,
      bitrate_kbps = 0,
      encoding = "virtual",
      channels = 0,
      duration_milliseconds = 0,
      duration_formatted = d.fmt.duration(0),
    }
  end

  local physics = ctx.audio.physics
  return {
    sample_rate = physics.sample_rate or 0,
    bits_per_sample = physics.bit_depth or 0,
    bitrate_kbps = physics.audio_bitrate or 0,
    encoding = physics.format or "",
    channels = physics.channels or 0,
    duration_milliseconds = ctx.duration,
    duration_formatted = d.fmt.duration(ctx.duration),
  }
end)

-- Player convention: `lyrics` holds synced LRC only.
tracks.tag("lyrics", function(ctx)
  if not ctx.lyrics_path or ctx.lyrics_path:sub(-4) ~= ".lrc" then
    return nil
  end
  return d.fs.read(ctx.lyrics_path)
end)

-- Player convention: `unsynced_lyrics` holds plain text only.
tracks.tag("unsynced_lyrics", function(ctx)
  if not ctx.lyrics_path or ctx.lyrics_path:sub(-4) == ".lrc" then
    return nil
  end
  return d.fs.read(ctx.lyrics_path)
end)
