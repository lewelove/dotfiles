datamile.library("my_year", { media = "album", label = "My Year",
  groupers = {
    "my_year_grouper",
  },
  orders = {
    "default",
    "date_added",
  },
  match = function(a)
    return d.get(a, "tags.my_year") ~= nil
  end,
})

datamile.grouper("my_year_grouper", { media = "album", label = "Year",
  select = function(a)
    return d.get(a, "tags.my_year")
  end,
})
