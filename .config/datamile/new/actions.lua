local root_dir = d.fs.normalize("~/dev/datamile")

local function rust_bin(name)
  return d.fs.normalize(d.fs.joinpath(root_dir, "target/release", name))
end

local function py_bin(name)
  return d.fs.normalize(d.fs.joinpath(root_dir, "actions", name))
end

local function add_arg(args, flag, val)
  if val == nil or val == "" or val == "Unknown" then
    return
  end
  if type(val) == "table" then
    val = table.concat(val, "; ")
    if val == "" or val == "Unknown" then
      return
    end
  end
  table.insert(args, flag)
  table.insert(args, tostring(val))
end

-- One run has one resolved target: `ctx.targets[1].lock[ctx.targets[1].media]`
-- is the parsed `<dir>/<media>.lock.json` entity, read below with `d.get`.

datamile.action("open_terminal", {
  label = "Open Terminal",
  description = "Open terminal inside album directory",
  run = function(ctx)
    local target = ctx.targets[1]
    d.system({ "alacritty" }, { cwd = d.get(target.lock[target.media], "location.path"), detach = true })
  end
})

datamile.action("open_config_in_terminal", {
  label = "Open Config in Terminal",
  description = "Open terminal inside Datamile configuration directory",
  run = function(ctx)
    local config_dir = d.fs.normalize("~/.config/datamile")
    d.system({ "alacritty", "-e", "sh", "-c", 'nvim -s <(printf " e")' }, { cwd = config_dir, detach = true })
  end
})

datamile.action("open_folder", {
  label = "Open Album Folder",
  description = "Open media directory in file manager",
  run = function(ctx)
    local target = ctx.targets[1]
    local lock_dir = d.get(target.lock[target.media], "location.path")
    d.system({ "xdg-open", lock_dir }, { detach = true })
  end
})

datamile.action("open_lock", {
  label = "Open Lock",
  description = "Open the compiled lock in default viewer",
  run = function(ctx)
    local target = ctx.targets[1]
    local lock_dir = d.get(target.lock[target.media], "location.path")
    d.system({ "alacritty", "-e", "sh", "-c", "nvim " .. target.media .. ".lock.json" .. ' -s <(printf " e")' }, { cwd = lock_dir, detach = true })
  end
})

datamile.action("open_anchor_manifest", {
  label = "Open Anchor Manifest",
  description = "Edit the album's anchor manifest in a terminal editor",
  run = function(ctx)
    local target = ctx.targets[1]
    local manifest = d.fs.joinpath(d.get(target.lock[target.media], "location.path"), "album.toml")
    d.system({ "alacritty", "-e", "nvim", manifest }, { detach = true })
  end
})

datamile.action("theme", {
  label = "Generate Theme",
  description = "Extract dominant colors from album cover",
  run = function(ctx)
    local target = ctx.targets[1]
    local args = {
      rust_bin("theme"),
      "--path", d.get(target.lock[target.media], "location.path"),
      "--algo", "kmeansnv",
      "--sort", "gradient",
      "--args", "k=12,n=12,d=0.0",
      "--threshold", "0.001",
      "--open-with", "nvl"
    }
    if d.list.contains(ctx.options, "--force") or d.list.contains(ctx.options, "-f") then
      table.insert(args, "--force")
    end
    d.system(args, { stdio = "inherit" })
  end
})

datamile.action("collect", {
  label = "Collect Metadata",
  description = "Fetch and scaffold album from Discogs or MusicBrainz URL",
  run = function(ctx)
    local url = d.str.trim(ctx.options[1] or "")
    if url == "" then
      error("collect: URL argument is required in options")
    end

    local args = {
      rust_bin("collect"),
      "--url", url,
      "--root", d.fs.normalize("/run/media/lewelove/1000xhome/backup-everything/FB2K/Virtual Albums Stage/"),
      "--format-album", "{albumartist} - {album}"
    }

    -- The collect binary reads the Discogs token from the DISCOGS_TOKEN env
    -- var, so the dotenv key is renamed when it is handed over.
    local secrets = d.fs.read_dotenv("~/.secrets/discogs.env")
    local token = secrets and secrets.DISCOGS_API_TOKEN
    local opts = { stdio = "inherit" }
    if token and token ~= "" then
      opts.env = { DISCOGS_TOKEN = token }
    end

    d.system(args, opts)
  end
})

datamile.action("mbf", {
  label = "MusicBrainz Fetch",
  description = "Fetch raw JSON metadata from MusicBrainz",
  run = function(ctx)
    local target = ctx.targets[1]
    local url = d.str.trim(ctx.options[1] or "")
    local info_dir = d.fs.joinpath(d.get(target.lock[target.media], "location.path"), "Info")
    local rel_file = d.fs.joinpath(info_dir, "musicbrainz_release.json")
    local rg_file = d.fs.joinpath(info_dir, "musicbrainz_releasegroup.json")

    d.system({
      rust_bin("musicbrainz_fetch"),
      "--url", url,
      "-o", rel_file,
      "--retry", "3"
    }, { stdio = "inherit" })

    local rel_data = d.fs.read_json(rel_file)
    local rg_id = d.get(rel_data, "release-group.id")

    d.system({ "sleep", "1" })

    d.system({
      rust_bin("musicbrainz_fetch"),
      "--release-group-id", rg_id,
      "-o", rg_file,
      "--retry", "3"
    }, { stdio = "inherit" })
  end
})

datamile.action("mbffid", {
  label = "MusicBrainz Fetch From ID",
  description = "Fetch raw JSON metadata from MusicBrainz using id.toml",
  run = function(ctx)
    local target = ctx.targets[1]
    local dir = d.get(target.lock[target.media], "location.path")
    local id_path = d.fs.joinpath(dir, "id.toml")
    local id_data = d.fs.read_toml(id_path)
    local rel_id = d.get(id_data, "album.musicbrainz_albumid")

    local info_dir = d.fs.joinpath(dir, "Info")
    local rel_file = d.fs.joinpath(info_dir, "musicbrainz_release.json")
    local rg_file = d.fs.joinpath(info_dir, "musicbrainz_releasegroup.json")

    d.system({
      rust_bin("musicbrainz_fetch"),
      "--release-id", rel_id,
      "-o", rel_file,
      "--retry", "3"
    }, { stdio = "inherit" })

    local rel_data = d.fs.read_json(rel_file)
    local rg_id = d.get(rel_data, "release-group.id")

    d.system({ "sleep", "1" })

    d.system({
      rust_bin("musicbrainz_fetch"),
      "--release-group-id", rg_id,
      "-o", rg_file,
      "--retry", "3"
    }, { stdio = "inherit" })
  end
})

datamile.action("embed", {
  label = "Embed Tags",
  description = "Embed metadata from album.lock.json into audio files",
  run = function(ctx)
    local target = ctx.targets[1]
    local album = target.lock[target.media]
    local dir = d.get(album, "location.path")
    local tracks = d.get(album, "nodes.track") or {}

    local args = {
      rust_bin("embed"),
      "--delete-other-tags",
      "--delete-other-covers",
    }

    -- The album cover source is inside the entity directory.
    local cover_path = d.get(album, "images.main.1.source.file.path")
    if cover_path then
      add_arg(args, "--cover", d.fs.joinpath(dir, cover_path))
    end

    local multi_disc = (d.get(album, "objects.info.total_discs") or 1) > 1

    for _, track in ipairs(tracks) do
      add_arg(args, "--track", track.location.path)
      add_arg(args, "--album", d.get(album, "tags.album"))
      add_arg(args, "--albumartist", d.get(album, "tags.albumartist"))
      add_arg(args, "--date", d.get(album, "tags.date"))
      add_arg(args, "--genre", d.get(album, "tags.genre"))
      add_arg(args, "--comment", d.get(album, "tags.comment"))
      add_arg(args, "--musicbrainz-albumid", d.get(album, "tags.musicbrainz_albumid"))
      add_arg(args, "--musicbrainz-releasegroupid", d.get(album, "tags.musicbrainz_releasegroupid"))
      add_arg(args, "--musicbrainz-albumartistid", d.get(album, "tags.musicbrainz_albumartistid"))
      add_arg(args, "--releasetype", d.get(album, "tags.musicbrainz_releasetype"))
      add_arg(args, "--releasecountry", d.get(album, "tags.releasecountry"))
      add_arg(args, "--publisher", d.get(album, "tags.label"))
      add_arg(args, "--catalognumber", d.get(album, "tags.catalognumber"))
      add_arg(args, "--title", d.get(track, "tags.title"))
      add_arg(args, "--artist", d.get(track, "tags.artist"))
      add_arg(args, "--tracknumber", d.get(track, "tags.tracknumber"))

      if multi_disc then
        add_arg(args, "--discnumber", d.get(track, "tags.discnumber"))
      end

      add_arg(args, "--musicbrainz-releasetrackid", d.get(track, "tags.musicbrainz_releasetrackid"))
      add_arg(args, "--musicbrainz-trackid", d.get(track, "tags.musicbrainz_recordingid"))
      add_arg(args, "--musicbrainz-artistid", d.get(track, "tags.musicbrainz_artistid"))
      add_arg(args, "--replaygain-track-gain", d.get(track, "tags.replaygain_track_gain"))
      add_arg(args, "--lyrics", d.get(track, "tags.lyrics") or d.get(track, "tags.unsynced_lyrics"))
    end

    -- No terminal means nobody can answer the diff prompt, so skip it.
    if not ctx.isatty then
      table.insert(args, "-y")
    end

    d.system(args, { stdio = ctx.isatty and "inherit" or "pipe" })
  end
})

datamile.action("rename", {
  label = "Rename Files",
  description = "Standardize track filenames according to metadata",
  run = function(ctx)
    local target = ctx.targets[1]
    local args = { py_bin("rename"), "--path", d.get(target.lock[target.media], "location.path") }
    if d.list.contains(ctx.options, "--auto") or d.list.contains(ctx.options, "-y") then
      table.insert(args, "-y")
    end
    d.system(args, { stdio = ctx.isatty and "inherit" or "pipe" })
  end
})

datamile.action("lyrics", {
  label = "Fetch Lyrics",
  description = "Fetch track lyrics from Genius",
  run = function(ctx)
    local target = ctx.targets[1]
    local secrets = d.fs.read_dotenv("~/.secrets/datamile.env")
    local token = secrets and secrets.GENIUS_ACCESS_TOKEN
    local args = { py_bin("lyrics") }
    add_arg(args, "--path", d.get(target.lock[target.media], "location.path"))
    add_arg(args, "--token", token)
    d.system(args, { stdio = "inherit" })
  end
})

datamile.action("search_cover", {
  label = "Search Cover",
  description = "Search high-res artwork on MusicHoarders",
  run = function(ctx)
    local target = ctx.targets[1]
    local album = target.lock[target.media]
    local artist = d.get(album, "tags.albumartist") or d.get(album, "tags.artist")
    local title = d.get(album, "tags.album")
    local args = { py_bin("search_cover") }
    if artist and title then
      add_arg(args, "--artist", artist)
      add_arg(args, "--album", title)
    else
      add_arg(args, "--path", d.get(album, "location.path"))
    end
    d.system(args, { detach = true })
  end
})

datamile.action("cover_metrics", {
  label = "Cover Metrics",
  description = "Calculate chroma and entropy for album cover",
  run = function(ctx)
    local target = ctx.targets[1]
    local args = { rust_bin("calculate_cover_metrics"), "--path", d.get(target.lock[target.media], "location.path") }
    if d.list.contains(ctx.options, "--force") or d.list.contains(ctx.options, "-f") then
      table.insert(args, "--force")
    end
    d.system(args, { stdio = "inherit" })
  end
})

datamile.action("mbs", {
  label = "MusicBrainz Search",
  description = "Search release groups on MusicBrainz",
  run = function(ctx)
    local launcher = (jit and jit.os == "OSX") and "open" or "xdg-open"

    local function search_mb(artist, title)
      local query
      if artist == "" then
        query = string.format('releasegroup:"%s"', title)
      elseif title == "" then
        query = string.format('artist:"%s"', artist)
      else
        query = string.format('artist:"%s" AND releasegroup:"%s"', artist, title)
      end

      local encoded = ""
      for c in query:gmatch(".") do
        if c:match("[%w_.~-]") then
          encoded = encoded .. c
        else
          encoded = encoded .. string.format("%%%02X", string.byte(c))
        end
      end

      local url = string.format(
        "https://musicbrainz.org/search?type=release_group&method=advanced&query=%s",
        encoded
      )
      d.system({ launcher, url }, { detach = true })
    end

    local target = ctx.targets[1]
    local album = target and target.lock[target.media]
    if album then
      local artist = d.get(album, "tags.albumartist") or d.get(album, "tags.artist") or ""
      local title = d.get(album, "tags.album") or ""
      if artist ~= "" or title ~= "" then
        search_mb(artist, title)
        return
      end
    end

    local option = d.str.trim(ctx.options[1] or "")
    if option == "" then
      return
    end

    local parts = d.str.split(option, " - ", { plain = true })
    if #parts >= 2 then
      search_mb(d.str.trim(parts[1]), d.str.trim(parts[2]))
    else
      search_mb("", d.str.trim(option))
    end
  end
})

datamile.action("css", {
  label = "Copy Search String",
  description = "Copy 'Artist - Album' search string to clipboard",
  run = function(ctx)
    local target = ctx.targets[1]
    local album = target.lock[target.media]
    local artist = d.get(album, "tags.albumartist") or d.get(album, "tags.artist") or ""
    local title = d.get(album, "tags.album") or ""

    if artist ~= "" and title ~= "" then
      local query = string.format("%s - %s", artist, title)
      d.system({ "wl-copy" }, { stdin = query, detach = true })
    end
  end
})

datamile.action("cs", {
  label = "Cover Source",
  description = "Download cover image from URL",
  run = function(ctx)
    local url = ctx.options[1]
    if not url then
      error("cs: URL argument is required in options")
    end
    local ext = url:gsub("%?.*$", ""):match("(%.[^./\\]+)$") or ""
    local file = string.format("Digital Covers/source%d%s", os.time(), ext)
    d.system({ "mkdir", "-p", "Digital Covers" })
    d.system({ "wget", "-O", file, url }, { stdio = "inherit" })
  end
})

datamile.action("rts", {
  label = "RuTracker Search",
  description = "Search album releases on RuTracker",
  run = function(ctx)
    local target = ctx.targets[1]
    local id = target and d.get(target.lock[target.media], "id")
    local query = d.str.trim(id or ctx.options[1] or "")
    if query == "" then return end

    local url = "https://rutracker.org/forum/tracker.php?nm=" .. d.str.uri_encode(query)
    d.system({ "xdg-open", url }, { detach = true })
  end,
})
