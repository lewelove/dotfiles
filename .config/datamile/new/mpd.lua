-- Track paths for one album, in node order. Virtual tracks have no location.
local function album_paths(album, disc)
  local paths = {}
  local tracks = album and album.nodes and album.nodes.track or {}
  for _, track in ipairs(tracks) do
    local path = track.location and track.location.path
    local track_disc = tonumber(track.tags and track.tags.discnumber or 1) or 1
    if path ~= nil and (disc == nil or track_disc == disc) then
      table.insert(paths, path)
    end
  end
  return paths
end

-- Collect the paths for every target in request order.
local function paths_for(targets, disc)
  local paths = {}
  for _, target in ipairs(targets) do
    local album = target.lock[target.media]
    for _, path in ipairs(album_paths(album, disc)) do
      table.insert(paths, path)
    end
  end
  return paths
end

-- Fail when an album or disc has no track that can play.
local function require_paths(paths, owner)
  if #paths == 0 then
    error(owner .. ": no playable tracks")
  end
  return paths
end

-- Read the disc number from the first option.
local function disc_option(ctx, owner)
  local disc = tonumber(ctx.options[1])
  if disc == nil then
    error(owner .. ": disc number is required in options[0]")
  end
  return disc
end

declare.action("play_album", "Play Album", "Replace the queue with every track of the album", {
  run = function(ctx)
    local paths = require_paths(paths_for(ctx.targets, nil), "play_album")
    d.mpd.replace(paths, { start = 0 })
  end,
})

declare.action("queue_album", "Queue Album", "Add every track of the album to the end of the queue", {
  run = function(ctx)
    local paths = require_paths(paths_for(ctx.targets, nil), "queue_album")
    d.mpd.add(paths)
  end,
})

declare.action("play_disc", "Play Disc", "Replace the queue with every track of one disc", {
  run = function(ctx)
    local disc = disc_option(ctx, "play_disc")
    local paths = require_paths(paths_for(ctx.targets, disc), "play_disc")
    d.mpd.replace(paths, { start = 0 })
  end,
})

declare.action("queue_disc", "Queue Disc", "Add every track of one disc to the end of the queue", {
  run = function(ctx)
    local disc = disc_option(ctx, "queue_disc")
    local paths = require_paths(paths_for(ctx.targets, disc), "queue_disc")
    d.mpd.add(paths)
  end,
})

declare.action("play_track", "Play Track", "Play the chosen track from its disc", {
  run = function(ctx)
    for _, target in ipairs(ctx.targets) do
      local track = target.value
      if track == nil or track.location == nil then
        error("play_track: track has no location")
      end

      local album = target.lock[target.media]
      local disc = tonumber(track.tags and track.tags.discnumber or 1) or 1
      local paths = require_paths(album_paths(album, disc), "play_track")

      local start = nil
      for index, path in ipairs(paths) do
        if path == track.location.path then
          start = index - 1
          break
        end
      end
      if start == nil then
        error("play_track: track is not in its album disc list")
      end

      d.mpd.replace(paths, { start = start })
    end
  end,
})

declare.action("toggle_pause", "Play or Pause", "Toggle playback for the current track", {
  run = function()
    local state = d.mpd.session().state
    if state == "playing" then
      d.mpd.pause()
    elseif state == "paused" then
      d.mpd.resume()
    else
      d.mpd.play()
    end
  end,
})

declare.action("next", "Next Track", "Skip to the next queue item", {
  run = function()
    d.mpd.next()
  end,
})

declare.action("previous", "Previous Track", "Go back to the previous queue item", {
  run = function()
    d.mpd.previous()
  end,
})

declare.action("jump", "Jump", "Play one queue item by its id", {
  run = function(ctx)
    local id = tonumber(ctx.options[1])
    if id == nil then
      error("jump: queue item id is required in options[0]")
    end
    d.mpd.jump(id)
  end,
})
