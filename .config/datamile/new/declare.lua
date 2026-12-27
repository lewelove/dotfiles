-- Each role emits one primitive and its UI preset together.
declare = {
  action = function(name, label, description, args)
    d.action(name, args)
    local preset = { action = name }
    if label ~= nil then
      preset.label = label
    end
    if description ~= nil then
      preset.description = description
    end
    d.preset({ "action", name }, preset)
  end,

  filter = function(name, label, args)
    d.filter(name, args)
    local preset = { predicate = { filter = name } }
    if label ~= nil then
      preset.label = label
    end
    d.preset({ "filter", name }, preset)
  end,

  group = function(name, label, args)
    d.facet(name, args)
    local preset = { split = { { facet = name } } }
    if label ~= nil then
      preset.label = label
    end
    d.preset({ "group", name }, preset)
  end,

  order = function(name, label, args)
    d.order(name, args)
    local preset = { sequence = { order = name } }
    if label ~= nil then
      preset.label = label
    end
    d.preset({ "order", name }, preset)
  end,

  library = function(name, label, args)
    local preset = {}
    for key, value in pairs(args or {}) do
      preset[key] = value
    end
    if label ~= nil then
      preset.label = label
    end
    d.preset({ "library", name }, preset)
  end,

  shelf = function(name, label, args)
    local preset = {}
    for key, value in pairs(args or {}) do
      preset[key] = value
    end
    if label ~= nil then
      preset.label = label
    end
    d.preset({ "shelf", name }, preset)
  end,

  cabinet = function(name, label, args)
    local preset = {}
    for key, value in pairs(args or {}) do
      preset[key] = value
    end
    if label ~= nil then
      preset.label = label
    end
    d.preset({ "cabinet", name }, preset)
  end,
}
