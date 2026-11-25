datamile.library("foobar", { media = "album", label = "Foobar2000",
  groupers = {
    "year_added_foobar",
  },
  orders = {
    "date_added_foobar",
  },
  match = function(a)
    return d.get(a, "tags.date_added_foobar") ~= nil
  end,
})

datamile.grouper("year_added_foobar", { media = "album", label = "Year Added",
  select = function(a)
    local date = d.get(a, "tags.date_added_foobar")
    if date and #date >= 4 then return date:sub(1, 4) end
  end,
})

datamile.order("date_added_foobar", { media = "album", label = "Date Added",
  reverse = true,
  sort = function(a)
    return d.get(a, "tags.date_added_foobar") or ""
  end,
})
