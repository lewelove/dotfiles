-- Media-agnostic album root: everything the old Rust album compiler knew lives
-- here as plain Lua hooks.

local LIB = library_root()

local AUDIO_EXTENSIONS = {
  "flac", "mp3", "m4a", "wav", "ogg", "opus", "aiff", "aif", "ape", "wv",
}

local function audio_files(path)
  return d.fs.files(path, {
    ext = AUDIO_EXTENSIONS,
    recursive = true,
    paths_only = true,
  })
end

-- Manifest entries are joined to audio files positionally, both sorted by
-- (disc, track, original index) and natural path.
local function sorted_entries(entries)
  local indexed = {}
  for i, entry in ipairs(entries) do
    indexed[#indexed + 1] = { entry = entry, index = i }
  end

  table.sort(indexed, function(a, b)
    local ad = d.str.leading_int(tostring(a.entry.discnumber or 1)) or 1
    local bd = d.str.leading_int(tostring(b.entry.discnumber or 1)) or 1
    if ad ~= bd then return ad < bd end

    local at = d.str.leading_int(tostring(a.entry.tracknumber or 0)) or 0
    local bt = d.str.leading_int(tostring(b.entry.tracknumber or 0)) or 0
    if at ~= bt then return at < bt end

    return a.index < b.index
  end)

  local out = {}
  for i, item in ipairs(indexed) do
    out[i] = item.entry
  end
  return out
end

local function merge(base, extra)
  local merged = {}
  for key, value in pairs(base or {}) do
    merged[key] = value
  end
  for key, value in pairs(extra or {}) do
    merged[key] = value
  end
  return merged
end

local function mb_track(release, entry)
  if not release or not release.media then
    return nil
  end

  local disc = d.str.leading_int(tostring(entry.discnumber or 1)) or 1
  local track = d.str.leading_int(tostring(entry.tracknumber or 0)) or 0

  for _, medium in ipairs(release.media) do
    if (tonumber(medium.position) or 1) == disc then
      for _, candidate in ipairs(medium.tracks or {}) do
        if (tonumber(candidate.position) or 0) == track then
          return candidate
        end
      end
    end
  end

  return nil
end

local function earliest_date(history)
  local keys = {
    "date_added_youtube",
    "date_added_applemusic",
    "date_added_foobar",
    "date_added_datamile",
    "date_added_applemusic_unknown",
    "date_added_datamile_unknown",
  }

  local earliest = nil
  for _, key in ipairs(keys) do
    local value = history[key]
    if value and value ~= "" and (not earliest or value < earliest) then
      earliest = value
    end
  end
  return earliest
end

local function find_lyrics(album_path, entry, total_discs)
  local disc = d.str.leading_int(tostring(entry.discnumber or 1)) or 1
  local track = d.str.leading_int(tostring(entry.tracknumber or 0)) or 0

  local patterns = {}
  if total_discs > 1 then
    table.insert(patterns, string.format("^0*%d%%.0*%d[%%s%%._%%-]", disc, track))
    table.insert(patterns, string.format("^0*%d%%-0*%d[%%s%%._%%-]", disc, track))
    table.insert(patterns, string.format("^%d%02d[%%s%%._%%-]", disc, track))
  end
  table.insert(patterns, string.format("^0*%d[%%s%%._%%-]", track))

  for _, folder in ipairs({ "Lyrics", "lyrics" }) do
    local dir = d.fs.joinpath(album_path, folder)
    for _, file in ipairs(d.fs.files(dir, { ext = { "lrc", "txt" } })) do
      for _, pattern in ipairs(patterns) do
        if file.name:find(pattern) then
          return file.path
        end
      end
    end
  end
  return nil
end

local tracks = d.media.node("track", {
  playable = true,

  ctx = function(ctx)
    local parent = ctx.parent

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

tracks.tag("artist", function(ctx) return ctx.merged.artist end)
tracks.tag("albumartist", function(ctx) return ctx.merged.albumartist end)
tracks.tag("album", function(ctx) return ctx.merged.album end)
tracks.tag("title", function(ctx) return ctx.merged.title end)
tracks.tag("date", function(ctx) return ctx.merged.date end)
tracks.tag("genre", function(ctx) return ctx.merged.genre end)
tracks.tag("composer", function(ctx) return ctx.merged.composer end)
tracks.tag("ctdbid", function(ctx)
  return d.fn.type_check(ctx.merged.ctdbid, "string")
end)
tracks.tag("instrumental", function(ctx)
  return d.fn.type_check(ctx.merged.instrumental, "boolean")
end)
tracks.tag("replaygain_track_gain", function(ctx)
  return d.fn.type_check(ctx.merged.replaygain_track_gain, "string")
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

-- Player convention: `lyrics` holds synced LRC, `unsynced_lyrics` plain text.
tracks.tag("lyrics", function(ctx)
  if not ctx.lyrics_path or ctx.lyrics_path:sub(-4) ~= ".lrc" then
    return nil
  end
  return d.fs.read(ctx.lyrics_path)
end)

tracks.tag("unsynced_lyrics", function(ctx)
  if not ctx.lyrics_path or ctx.lyrics_path:sub(-4) == ".lrc" then
    return nil
  end
  return d.fs.read(ctx.lyrics_path)
end)

local album = d.media.root("album", {
  init = LIB,

  select = function(dir)
    return d.fs.roots(dir, { markers = { "album.toml", "virtual.toml" } })
  end,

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
    ctx.cover = d.fs.first(ctx.path, {
      "cover.png", "cover.jpg", "cover.jpeg",
      "folder.png", "folder.jpg", "folder.jpeg",
    })
    ctx.date_added = earliest_date(ctx.history)

    local discs = {}
    for _, entry in ipairs(ctx.sorted) do
      discs[d.str.leading_int(tostring(entry.discnumber or 1)) or 1] = true
    end
    ctx.total_discs = 0
    for _ in pairs(discs) do
      ctx.total_discs = ctx.total_discs + 1
    end
    ctx.total_discs = math.max(ctx.total_discs, 1)

    ctx.duration = 0
    if not ctx.virtual then
      for _, file in ipairs(ctx.files) do
        ctx.duration = ctx.duration + (d.fs.read_audio(file).physics.duration_ms or 0)
      end
    end
  end,

  id = function(ctx)
    local artist = d.fn.coalesce(ctx.album.albumartist, ctx.album.artist, "Unknown")
    local raw_date = tostring(d.fn.coalesce(ctx.album.date, ""))
    local year = raw_date:match("%d%d%d%d") or "Unknown"
    local name = d.fn.coalesce(ctx.album.album, "Unknown")
    return string.format("%s - %s - %s", artist, year, name)
  end,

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
album.tag("comment", function(ctx)
  local country = ctx.album.country or ""
  local label = ctx.album.label or ""
  local catalog = ctx.album.catalognumber or ""

  if country == "" and label == "" and catalog == "" then
    return d.fn.type_check(ctx.album.comment, "string")
  end

  local date = ctx.album.release_date or ""
  local parts = {}
  if date:sub(1, 4) ~= "" then table.insert(parts, date:sub(1, 4)) end
  if country ~= "" then table.insert(parts, country) end
  if label ~= "" then table.insert(parts, label) end
  if catalog ~= "" then table.insert(parts, catalog) end
  return table.concat(parts, " ")
end)
album.tag("date_added", function(ctx) return ctx.date_added end)

for _, key in ipairs({
  "date_added_foobar",
  "date_added_applemusic",
  "date_added_youtube",
  "date_added_datamile",
  "date_added_applemusic_unknown",
  "date_added_datamile_unknown",
}) do
  album.tag(key, function(ctx)
    return d.fn.type_check(ctx.history[key], "datetime")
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

album.image("main", function(ctx)
  return {
    fit = { "crop", 1080, 1080 },
    filter = "catmullrom",
    sources = ctx.cover,
  }
end)
