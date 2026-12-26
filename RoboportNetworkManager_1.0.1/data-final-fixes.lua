local masks = require("collision-mask-util")
local layer = "rpg-spacing"
data:extend({
  {type="collision-layer", name=layer},
  {
    type="simple-entity-with-owner", name="rpg-spacing-limit",
    icon="__base__/graphics/icons/roboport.png",
    flags={"not-on-map","not-blueprintable","not-deconstructable","not-flammable",
      "not-repairable","placeable-off-grid","not-in-kill-statistics"},
    hidden=true,
    selectable_in_game=false,
    collision_mask={layers={[layer]=true}},
    collision_box={{-0.05,-0.05},{0.05,0.05}},
    picture={filename="__core__/graphics/empty.png",width=1,height=1}
  }
})
for _, port in pairs(data.raw.roboport) do
  local mask = table.deepcopy(masks.get_mask(port))
  mask.layers[layer] = true
  port.collision_mask = mask
end
