datamile.cabinet("main", { label = "Main Cabinet",
  shelves = {
    "added_this_year",
    "added_this_year_real",
    "hauntology",
    "ambient50",
    "virtual",
    "signalwave",
  },
  orders = {
    "az",
    "year",
    "date_added",
  },
})

datamile.shelf("added_this_year", { label = "Added This Year",
  reverse = true,
  match = function(a)
    local date = d.get(a, "tags.date_added")
    return date and date:sub(1, 4) == os.date("%Y")
  end,
  sort = function(a)
    return d.get(a, "tags.date_added") or ""
  end,
})

datamile.shelf("added_this_year_real", { label = "Added This Year Non-Virtual",
  reverse = true,
  match = function(a)
    local date = d.get(a, "tags.date_added")
    return date and date:sub(1, 4) == os.date("%Y") and d.get(a, "objects.info.virtual") == false
  end,
  sort = function(a)
    return d.get(a, "tags.date_added") or ""
  end,
})

datamile.shelf("virtual", { label = "Virtual Albums",
  reverse = true,
  match = function(a)
    return d.get(a, "objects.info.virtual") == true
  end,
  sort = function(a)
    return d.get(a, "tags.date_added") or ""
  end,
})

local ambient50 = d.fs.read_lines("~/.config/datamile/shelves/Ambient50.txt")

datamile.shelf("ambient50", { label = "Ambient 50",
  match = function(a)
    local id = d.get(a, "tags.path")
    return ambient50[id]
  end,
  sort = function(a)
    local id = d.get(a, "tags.path")
    return ambient50[id]
  end,
})

datamile.shelf("signalwave", { label = "Signalwave",
  match = function(a)
    local genre = d.get(a, "tags.genre")
    return contains(genre, "Signalwave")
  end,
  sort = function(a)
    return d.get(a, "tags.albumartist")
  end,
})

datamile.shelf("hauntology", { label = "Hauntology & Lost Futures",
  match = function(a)
    local artist = d.get(a, "tags.albumartist")
    return artist == "The Caretaker"
        or artist == "Leyland Kirby"
  end,
  sort = function(a)
    return d.get(a, "tags.album")
  end,
})
