local icon = "__base__/graphics/icons/roboport.png"
local selection = {
  border_color = {0.1, 0.9, 1},
  mode = {"any-entity", "same-force"},
  entity_type_filters = {"roboport"},
  cursor_box_type = "copy"
}

data:extend({
  {
    type = "custom-input", name = "rpg-confirm", key_sequence = "",
    linked_game_control = "confirm-gui", consuming = "none"
  },
  {
    type = "shortcut", name = "rpg-choose", action = "lua",
    localised_name = {"shortcut-name.rpg-choose"},
    order = "b[blueprints]-z[roboport-groups]",
    icon = icon, icon_size = 64, small_icon = icon, small_icon_size = 64,
    style = "blue"
  },
  {
    type = "selection-tool", name = "rpg-tool", icon = icon,
    hidden = true, stack_size = 1, subgroup = "other",
    flags = {"only-in-cursor", "not-stackable", "spawnable"},
    select = selection, alt_select = table.deepcopy(selection)
  }
})
