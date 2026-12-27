function contains(val, target)
  if type(val) == "string" then
    return val:find(target, 1, true) ~= nil
  elseif type(val) == "table" then
    for _, item in ipairs(val) do
      if tostring(item):find(target, 1, true) then return true end
    end
  end
  return false
end

function clean_artist(artist)
  if not artist or artist == "" then return "" end
  local lower = artist:lower()
  if lower:sub(1, 4) == "the " then
    return artist:sub(5)
  end
  return artist
end

function contains_in_table(tbl, target, exact)
  if type(tbl) ~= "table" or target == nil then
    return false
  end

  local is_exact = (exact == nil or exact == true)

  for _, val in pairs(tbl) do
    if is_exact then
      if val == target then
        return true
      end
    else
      if type(val) == "string" and type(target) == "string" then
        if val:find(target, 1, true) ~= nil then
          return true
        end
      elseif tostring(val) == tostring(target) then
        return true
      end
    end

    if type(val) == "table" and contains_in_table(val, target, exact) then
      return true
    end
  end

  return false
end

function format_duration(ms)
  if not ms or ms <= 0 then return "0m" end
  local total_secs = math.floor(ms / 1000)
  local hours = math.floor(total_secs / 3600)
  local mins = math.floor((total_secs % 3600) / 60)
  if hours > 0 then
    return string.format("%dh %dm", hours, mins)
  end
  return string.format("%dm", mins)
end

function format_duration_clock(ms)
  if not ms or ms <= 0 then return "00:00" end

  local total_secs = math.floor(ms / 1000)
  local hours = math.floor(total_secs / 3600)
  local mins = math.floor((total_secs % 3600) / 60)
  local secs = total_secs - (hours * 3600) - (mins * 60)

  local hours_str = string.format("%d", hours)
  local mins_str = ""
  local secs_str = ""

  if mins < 10 then
    mins_str = string.format("0%d", mins)
  else
    mins_str = string.format("%d", mins)
  end

  if secs < 10 then
    secs_str = string.format("0%d", secs)
  else
    secs_str = string.format("%d", secs)
  end

  return hours_str .. ":" .. mins_str .. ":" .. secs_str
end

-- The library is mounted differently on each machine, so album roots read the
-- path from here instead of hardcoding one host's layout.
local LIBRARY_ROOTS = {
  box = "/home/lewelove/library/",
  blr = "/run/media/lewelove/x2000/backup-everything/FB2K/Library Historyfied!/",
  disk = "/run/media/lewelove/x2000/backup-everything/FB2K/Library Historyfied!/",
  home = "/run/media/lewelove/1000xhome/backup-everything/FB2K/Library Historyfied!/",
}

function library_root()
  -- Read the kernel file instead of running hostname, so the call works in a
  -- service whose PATH has no hostname binary.
  local host = d.str.trim(d.fs.read("/proc/sys/kernel/hostname"))
  local root = LIBRARY_ROOTS[host]
  if not root then
    error(string.format("no library root for host '%s'", host))
  end
  return root
end

-- The extensions the album compiler treats as audio. Kept here so the album
-- and track contexts cannot drift apart.
local AUDIO_EXTENSIONS = {
  "flac", "mp3", "m4a", "wav", "ogg", "opus", "aiff", "aif", "ape", "wv",
}

-- Every audio file under `path`, recursively, as absolute paths.
function audio_files(path)
  return d.fs.files(path, {
    ext = AUDIO_EXTENSIONS,
    recursive = true,
    paths_only = true,
  })
end

-- Manifest entries sorted by (disc, track, original index). `audio_files` walks
-- in natural path order, so entry i pairs with file i.
function sorted_entries(entries)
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

-- Pairs each audio file path with the manifest entry at the same position.
function entries_by_file(files, entries)
  local paired = {}
  for index, file in ipairs(files) do
    paired[file] = entries[index] or {}
  end
  return paired
end

-- Shallow merge of two tables. Keys from `extra` win on collisions.
function merge(base, extra)
  local merged = {}
  for key, value in pairs(base or {}) do
    merged[key] = value
  end
  for key, value in pairs(extra or {}) do
    merged[key] = value
  end
  return merged
end

-- The MusicBrainz track that matches an entry's disc and track number, or nil
-- when the release has no matching medium or track.
function mb_track(release, entry)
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

-- The earliest `date_added_*` value in a history table, or nil when the table
-- has none. Values are already sortable ISO-like strings.
function earliest_date(history)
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

-- Path to the first lyrics file whose name matches the track number, or nil.
-- Multi-disc albums try `disc-track` names first, then plain `track` names.
function find_lyrics(album_path, entry, total_discs)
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
