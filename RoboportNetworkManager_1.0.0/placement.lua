local M = {}
local coverage_plan = require("coverage")
local function range_cap()
  return settings.global["rpg-range-cap"].value
end

function M.help(coverage)
  if not coverage then return {"rpg.smart-help"} end
  return {"rpg.area-help",settings.global["rpg-range-multiplier"].value,range_cap()}
end

local function release_range(state)
  local character=state.range_character
  if character and character.valid then
    local bonus=character.character_build_distance_bonus
    if bonus>=state.range_added then
      character.character_build_distance_bonus=bonus-state.range_added
    end
  end
  state.range_character,state.range_added=nil,nil
end

-- Track only this mod's contribution so equipment and other bonuses survive.
local function update_range(index,state)
  if state.building then return end
  local p=game.get_player(index)
  local character=p and p.connected and p.controller_type==defines.controllers.character and p.character
  local stack=character and p.cursor_stack
  local port=stack and stack.valid_for_read and stack.prototype.place_result
  if not (port and port.type=="roboport" and M.coverage(index)) then
    if state.range_character then release_range(state) end
    return
  end
  if state.range_character and state.range_character~=character then release_range(state) end
  local previous=state.range_added or 0
  local bonus=character.character_build_distance_bonus
  -- A smaller absolute bonus means another mod replaced our contribution.
  if previous>bonus then previous=0 end
  local base=p.build_distance-previous
  local multiplier=settings.global["rpg-range-multiplier"].value
  local target=math.floor(math.min(base*multiplier,range_cap()))
  local needed=math.max(0,target-base)
  if needed~=previous then character.character_build_distance_bonus=bonus-previous+needed end
  state.range_character,state.range_added=character,needed
end

function M.coverage(index)
  return storage.coverage and storage.coverage[index] or false
end

function M.set_coverage(index, enabled)
  storage.coverage = storage.coverage or {}
  storage.coverage[index] = enabled or nil
  M.set(index, M.enabled(index))
end

function M.enabled(index)
  return storage.smart ~= nil and storage.smart[index] ~= nil
end

function M.set(index, enabled)
  storage.smart = storage.smart or {}
  if storage.smart[index] then release_range(storage.smart[index]) end
  storage.smart[index] = enabled and {} or nil
  if enabled then update_range(index,storage.smart[index]) end
  if storage.waiting then storage.waiting[index] = nil end
end

local function prototype(entity)
  if entity.type == "entity-ghost" then return entity.ghost_prototype end
  return entity.prototype
end

-- Electric coverage is the intersection of the pole's supply square
-- and the port's collision box. Use the actual pole quality.
local max_supply
local function supply_boxes(surface, force, origin, limit)
  if not max_supply then
    max_supply = 0
    for _, pole in pairs(prototypes.get_entity_filtered{{filter="type", type="electric-pole"}}) do
      for _, quality in pairs(prototypes.quality) do
        max_supply = math.max(max_supply, pole.get_supply_area_distance(quality))
      end
    end
  end
  local r = limit + max_supply
  local boxes = {}
  for _, pole in pairs(surface.find_entities_filtered{
    area={{origin.x-r,origin.y-r},{origin.x+r,origin.y+r}}, type="electric-pole", force=force
  }) do
    local pos = pole.position
    local radius = pole.prototype.get_supply_area_distance(pole.quality)
    boxes[#boxes+1] = {x=pos.x, y=pos.y, r=radius}
  end
  return boxes
end

local function powered(boxes, pos, box)
  for _, b in ipairs(boxes) do
    if pos.x+box.left_top.x < b.x+b.r and pos.x+box.right_bottom.x > b.x-b.r
      and pos.y+box.left_top.y < b.y+b.r and pos.y+box.right_bottom.y > b.y-b.r then
      return true
    end
  end
  return false
end

local function round(x) return math.floor(x+0.5) end

-- Project the drag onto the boundary of the square logistic area.
-- At a corner, keep at least one tile of shared edge.
local function plan(anchor, proto, dx, dy, direction, ghost)
  local origin, surface, force = anchor.position, anchor.surface, anchor.force
  local limit = math.floor(2 * proto.logistic_radius)
  local span = math.max(math.abs(dx), math.abs(dy))
  if span == 0 or limit < 1 then return nil end
  local x, y = round(dx*limit/span), round(dy*limit/span)
  if math.abs(x)==limit and math.abs(y)==limit then y = y - y/limit end
  local box = proto.collision_box
  local boxes = supply_boxes(surface, force, origin, limit+math.max(proto.tile_width,proto.tile_height))
  local fallback
  for i=limit,1,-1 do
    local pos = {x=origin.x+round(x*i/limit), y=origin.y+round(y*i/limit)}
    local covered = surface.has_global_electric_network or powered(boxes,pos,box)
    if (covered or not fallback) and surface.can_place_entity{
      name=proto.name, position=pos, direction=direction, force=force,
      build_check_type=ghost and defines.build_check_type.manual_ghost or defines.build_check_type.manual
    } then
      local choice = {position=pos, distance=i, covered=covered, limit=limit}
      if covered then return choice end
      fallback = choice
      if #boxes == 0 then break end
    end
  end
  return fallback
end

-- Only the current build attempt needs this collision. Clear before the next
-- attempt, including multiple placements in a single simulation tick.
local function clear_limit()
  local limit = storage.spacing_limit
  if limit and limit.valid then limit.destroy() end
  storage.spacing_limit = nil
end

local function block(surface, position)
  local limit = surface.create_entity{name="rpg-spacing-limit",position=position,force="neutral"}
  if limit then
    limit.destructible = false
    storage.spacing_limit = limit
  end
end

local function cursor_item(player)
  local stack, ghost = player.cursor_stack, player.cursor_ghost
  if ghost then return ghost.name, ghost.quality.name, true end
  if stack and stack.valid_for_read then return stack.prototype, stack.quality.name, false end
end

local function cancel(index)
  if storage.waiting then storage.waiting[index] = nil end
end

local function in_range(player, pos)
  local p = player.position
  return (pos.x-p.x)^2 + (pos.y-p.y)^2 <= player.build_distance^2
end

-- Use the engine's cursor build so it checks collisions and charges the
-- correct item. Only a covered destination may extend reach for this call.
local function place(player, state, job)
  local args = {position=job.position, direction=job.direction, build_mode=defines.build_mode.normal}
  local character = player.character
  local saved
  if job.covered and not in_range(player, job.position) and character and character.valid then
    saved = character.character_build_distance_bonus
    local p = player.position
    local distance = math.sqrt((job.position.x-p.x)^2 + (job.position.y-p.y)^2)
    local reach=math.ceil(distance)+2
    if job.area then reach=math.min(reach,range_cap()) end
    character.character_build_distance_bonus = saved + math.max(0,reach-player.build_distance)
  end
  state.building = true
  state.pending = {tick=game.tick, name=job.name}
  local ok, err = pcall(function()
    if player.can_build_from_cursor(args) then player.build_from_cursor(args) end
  end)
  state.building, state.pending = nil, nil
  if saved and character.valid then character.character_build_distance_bonus = saved end
  if not ok then log("RoboportNetworkManager: "..tostring(err)) end
end

local function process(index, job)
  local player, state = game.get_player(index), storage.smart[index]
  local anchor = state and state.anchor
  if not (player and player.connected and anchor and anchor.valid
      and player.surface == anchor.surface and player.force == anchor.force
      and player.controller_type == defines.controllers.character) then return cancel(index) end
  local item, quality, ghost = cursor_item(player)
  if not item or ghost or item.name ~= job.item or quality ~= job.quality then return cancel(index) end
  if not in_range(player, job.position) then
    if not job.covered then return end
    if job.area then
      local p=player.position
      if (job.position.x-p.x)^2+(job.position.y-p.y)^2>range_cap()^2 then return end
    end
  end
  cancel(index)
  if job.area and not coverage_plan(player.surface,player.force,job.position,item.place_result.logistic_radius) then return end
  place(player, state, job)
end

script.on_event(defines.events.on_player_cursor_stack_changed, function(e)
  local state=storage.smart and storage.smart[e.player_index]
  if state then update_range(e.player_index,state) end
end)

script.on_event(defines.events.on_tick, function()
  if storage.spacing_limit then clear_limit() end
  if storage.smart and storage.coverage then
    for index in pairs(storage.coverage) do
      local state=storage.smart[index]
      if state then update_range(index,state) end
    end
  end
  if storage.waiting then
    for index, job in pairs(storage.waiting) do process(index, job) end
    if not next(storage.waiting) then storage.waiting = nil end
  end
end)

local function snap(value, size)
  return size%2==0 and round(value) or math.floor(value)+0.5
end

local function area_step(e,player,state,proto,item,quality,manual)
  local pos={x=snap(e.position.x,proto.tile_width),y=snap(e.position.y,proto.tile_height)}
  local surface=player.surface
  local function skip()
    state.pending=nil
    block(surface,pos)
  end
  if not coverage_plan(surface,player.force,pos,proto.logistic_radius) then return skip() end
  if not surface.can_place_entity{name=proto.name,position=pos,force=player.force,
    direction=e.direction,build_check_type=manual and defines.build_check_type.manual
      or defines.build_check_type.manual_ghost} then return skip() end
  if not manual or in_range(player,pos) then
    cancel(e.player_index)
    return
  end
  local boxes=supply_boxes(surface,player.force,pos,math.max(proto.tile_width,proto.tile_height))
  local covered=surface.has_global_electric_network or powered(boxes,pos,proto.collision_box)
  storage.waiting=storage.waiting or {}
  if covered or not storage.waiting[e.player_index] then
    storage.waiting[e.player_index]={position=pos,covered=covered,direction=e.direction,
      name=proto.name,item=item.name,quality=quality,area=true}
  end
  skip()
end

local function before(e)
  if storage.spacing_limit then clear_limit() end
  local state = storage.smart and storage.smart[e.player_index]
  if not state or state.building then return end
  state.pending = nil
  if not e.created_by_moving then
    cancel(e.player_index)
    state.anchor = nil
  end
  local player = game.get_player(e.player_index)
  local item, quality, ghost = cursor_item(player)
  if not item then return end
  local proto = item.place_result
  if not proto or proto.type ~= "roboport" or not proto.logistic_radius then return end
  local coverage=M.coverage(e.player_index)
  if not coverage and storage.waiting and storage.waiting[e.player_index] then
    return block(player.surface, e.position)
  end
  local pending = {tick=e.tick, name=proto.name}
  state.pending = pending
  if not e.created_by_moving then
    local existing = player.surface.find_entity(proto.name,e.position)
    if existing and existing.force==player.force then state.anchor=existing end
    return
  end
  local manual = not ghost and e.build_mode == defines.build_mode.normal
    and player.controller_type == defines.controllers.character
  if coverage then return area_step(e,player,state,proto,item,quality,manual) end
  local anchor = state.anchor
  if not (anchor and anchor.valid and anchor.surface == player.surface
      and anchor.force == player.force and prototype(anchor).name == proto.name) then return end
  local dx, dy = e.position.x-anchor.position.x, e.position.y-anchor.position.y
  local span = math.max(math.abs(dx), math.abs(dy))
  if span < 1 then state.pending = nil; block(player.surface, e.position); return end
  local target = plan(anchor, proto, dx, dy, e.direction,
    ghost or e.build_mode ~= defines.build_mode.normal)
  if not target or span+0.01 < (target.covered and target.limit or target.distance) then
    state.pending = nil; block(player.surface, e.position)
  elseif manual and (not in_range(player, target.position)
      or not in_range(player, e.position) or span > target.distance+0.01) then
    state.pending = nil
    storage.waiting = storage.waiting or {}
    storage.waiting[e.player_index] = {position=target.position, covered=target.covered,
      direction=e.direction, name=proto.name, item=item.name, quality=quality}
    block(player.surface, e.position)
  else
    pending.target = target.position
  end
end

local function built(e)
  local state = storage.smart and storage.smart[e.player_index]
  local pending = state and state.pending
  local entity = e.entity
  if not pending or pending.tick ~= e.tick or not entity.valid
      or prototype(entity).name ~= pending.name then return end
  state.pending = nil

  local pos = pending.target
  if pos and (pos.x ~= entity.position.x or pos.y ~= entity.position.y) then
    local check = entity.type == "entity-ghost" and defines.build_check_type.manual_ghost or defines.build_check_type.manual
    entity.teleport(pos, nil, true, true, check)
  end
  state.anchor = entity
end

script.on_event(defines.events.on_pre_build, before)
script.on_event(defines.events.on_built_entity, built)
return M

