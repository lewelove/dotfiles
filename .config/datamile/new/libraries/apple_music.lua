datamile.library("apple_music", { media = "album", label = "Apple Music",
  groupers = {
    "year_added_applemusic",
    "genre",
    "decade",
  },
  orders = {
    "date_added_applemusic",
    "default",
    "az",
    "year",
  },
  match = function(a)
    return d.get(a, "tags.date_added_applemusic") ~= nil
  end,
})

datamile.grouper("year_added_applemusic", { media = "album", label = "Year Added",
  select = function(a)
    local date = d.get(a, "tags.date_added_applemusic")
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

datamile.order("date_added_applemusic", { media = "album", label = "Date Added",
  reverse = true,
  sort = function(a)
    return d.get(a, "tags.date_added_applemusic") or ""
  end,
})
