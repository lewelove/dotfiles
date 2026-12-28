-- Album root and its track node. The root comes first with every method it
-- owns, then the child node and its methods. Shared helpers live in
-- helpers.lua.

local LIB = library_root()
local METRICS_BIN = d.fs.normalize("~/dev/datamile/target/release/calculate_cover_metrics")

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
    ctx.discogs = d.fs.read_json(d.fs.joinpath(ctx.path, "Info/discogs_master.json"))
    ctx.files = audio_files(ctx.path)
    ctx.sorted = sorted_entries(ctx.entries)
    ctx.entries_by_file = entries_by_file(ctx.files, ctx.sorted)
    -- Cover image: the first file in natural order among the cover
    -- extensions. `cover.jpg` sorts before `folder.png`, and a folder with no
    -- cover gives `nil`.
    local covers = d.fs.files(ctx.path, {
      ext = { "png", "jpg", "jpeg" },
    })
    local cover = covers[1]
    ctx.cover = cover and cover.path
    -- Header only: width, height and format, or nil when there is no cover.
    ctx.cover_info = d.fs.read_image(ctx.cover)

    -- Cover metrics stay in the album. Recalculate them when the cover stamp
    -- changes, then keep using the same JSON file for the info hooks.
    ctx.metrics = nil
    if cover then
      local info_dir = d.fs.joinpath(ctx.path, "Info")
      local metrics_path = d.fs.joinpath(info_dir, "cover_metrics.json")
      local metrics = d.fs.read_json(metrics_path)
      local cache_matches = metrics
        and metrics.cover
        and metrics.cover.path == cover.path
        and metrics.cover.mtime == cover.mtime
        and metrics.cover.byte_size == cover.byte_size

      if not cache_matches then
        local run = d.system({ METRICS_BIN, cover.path })
        if not run.ok then
          error(string.format(
            "cover metrics failed for %s: %s",
            cover.path,
            d.str.trim(run.stderr)
          ))
        end

        local measured = d.json.decode(run.stdout)
        metrics = {
          cover = {
            path = cover.path,
            mtime = cover.mtime,
            byte_size = cover.byte_size,
          },
          chroma = measured.chroma,
          entropy = measured.entropy,
        }

        local made = d.system({ "mkdir", "-p", info_dir })
        if not made.ok then
          error(string.format("cannot create %s: %s", info_dir, d.str.trim(made.stderr)))
        end
        local written = d.system({ "tee", metrics_path }, {
          stdin = d.json.encode(metrics) .. "\n",
          stdout = "null",
        })
        if not written.ok then
          error(string.format("cannot write %s: %s", metrics_path, d.str.trim(written.stderr)))
        end
      end

      ctx.metrics = metrics
    end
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
  local value = d.fn.coalesce(ctx.album.date, ctx.album.release_date)
  return value ~= nil and tostring(value) or nil
end)

album.tag("albumartists", function(ctx)
  return d.fn.coalesce(ctx.album.albumartists)
end)

album.tag("media", function(ctx) return ctx.album.media end)

album.tag("collection", function(ctx) return ctx.album.collection end)

album.tag("shelves", function(ctx)
  return d.fn.coalesce(ctx.album.shelves)
end)

album.info("my_year", function(ctx)
  return d.fn.coalesce(ctx.album.my_year)
end)

album.info("replaygain_album_gain", function(ctx)
  return d.fn.coalesce(ctx.album.replaygain_album_gain)
end)

album.tag("genre", function(ctx)
  return d.fn.coalesce(ctx.album.genre, { "Unknown" })
end)

album.tag("styles", function(ctx)
  return d.fn.coalesce(ctx.discogs and ctx.discogs.styles)
end)

album.tag("custom_albumartist", function(ctx)
  return d.fn.coalesce(ctx.album.custom_albumartist, ctx.album.artistartist, ctx.album.albumartist)
end)

album.info("cover_chroma", function(ctx)
  return ctx.metrics and ctx.metrics.chroma
end)

album.info("cover_entropy", function(ctx)
  return ctx.metrics and ctx.metrics.entropy
end)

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

album.info("virtual", function(ctx) return ctx.virtual end)

album.info("total_tracks", function(ctx)
  return ctx.virtual and #ctx.entries or #ctx.files
end)

album.info("total_discs", function(ctx) return ctx.total_discs end)

album.info("duration_ms", function(ctx) return ctx.duration end)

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
    -- index. Physical tracks look up their manifest entry by the absolute
    -- file path in the node location.
    if parent.virtual then
      ctx.entry = parent.entries[ctx.item.index] or {}
    else
      ctx.entry = parent.entries_by_file[ctx.location.path] or {}
    end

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

tracks.info("instrumental", function(ctx)
  return d.fn.check(ctx.merged.instrumental, "boolean")
end)

tracks.info("replaygain_track_gain", function(ctx)
  return d.fn.check(ctx.merged.replaygain_track_gain, "string")
end)

tracks.info("tracknumber", function(ctx)
  local value = ctx.merged.tracknumber
  if value == nil or value == "" then return nil end
  return d.str.leading_int(tostring(value)) or value
end)

tracks.info("discnumber", function(ctx)
  local value = ctx.merged.discnumber
  if value == nil or value == "" then return nil end
  return d.str.leading_int(tostring(value)) or value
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
tracks.info("sample_rate", function(ctx)
  if ctx.parent.virtual then return 0 end
  return ctx.audio.physics.sample_rate or 0
end)

tracks.info("bits_per_sample", function(ctx)
  if ctx.parent.virtual then return 0 end
  return ctx.audio.physics.bit_depth or 0
end)

tracks.info("bitrate_kbps", function(ctx)
  if ctx.parent.virtual then return 0 end
  return ctx.audio.physics.audio_bitrate or 0
end)

tracks.info("encoding", function(ctx)
  if ctx.parent.virtual then return "virtual" end
  local encoding = ctx.audio.physics.format
  if encoding == nil or encoding == "" then
    return nil
  end
  return encoding
end)

tracks.info("channels", function(ctx)
  if ctx.parent.virtual then return 0 end
  return ctx.audio.physics.channels or 0
end)

tracks.info("duration_ms", function(ctx) return ctx.duration end)

-- Player convention: `lyrics` holds synced LRC only.
tracks.tag("lyrics", function(ctx)
  if not ctx.lyrics_path or ctx.lyrics_path:sub(-4) ~= ".lrc" then
    return nil
  end
  local text = d.fs.read(ctx.lyrics_path)
  return text ~= nil and text ~= "" and text or nil
end)

-- Player convention: `unsynced_lyrics` holds plain text only.
tracks.tag("unsynced_lyrics", function(ctx)
  if not ctx.lyrics_path or ctx.lyrics_path:sub(-4) == ".lrc" then
    return nil
  end
  local text = d.fs.read(ctx.lyrics_path)
  return text ~= nil and text ~= "" and text or nil
end)
