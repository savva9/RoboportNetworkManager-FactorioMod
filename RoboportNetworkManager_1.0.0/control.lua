local kind = defines.logistic_group_type.roboport
local window = "rpg_window"
local placement = require("placement")

local function close(p)
  local frame = p.gui.screen[window]
  if frame then frame.destroy() end
end

local function show(p)
  if p.gui.screen[window] then return close(p) end
  local frame = p.gui.screen.add{type="frame", name=window, direction="vertical"}
  local header = frame.add{type="flow", direction="horizontal"}
  header.drag_target = frame
  header.add{type="label", style="frame_title", caption={"rpg.title"}}.ignored_by_interaction = true
  local handle = header.add{type="empty-widget", style="draggable_space_header"}
  handle.style.horizontally_stretchable = true
  handle.style.height = 24
  handle.ignored_by_interaction = true
  header.add{type="sprite-button", name="rpg_cancel", style="frame_action_button",
    sprite="utility/close", hovered_sprite="utility/close_black",
    clicked_sprite="utility/close_black", tooltip={"gui.cancel-instruction"}}

  local body = frame.add{type="frame", name="body", direction="vertical",
    style="inside_shallow_frame_with_padding"}
  local heading = body.add{type="flow", direction="horizontal"}
  heading.style.vertical_align = "center"
  heading.style.horizontal_spacing = 10
  heading.style.bottom_margin = 6
  local port_icon = heading.add{type="sprite", sprite="item/roboport"}
  port_icon.style.size = 26
  port_icon.style.stretch_image_to_widget_size = true
  heading.add{type="label", style="heading_2_label", caption={"rpg.group"}}
  local names = p.force.get_logistic_groups(kind)
  table.sort(names)
  local items = {{"rpg.new"}}
  local index = 1
  for i, name in ipairs(names) do
    items[i+1] = name
    if name == storage[p.index] then index = i+1 end
  end
  local picker = body.add{type="flow", direction="horizontal", name="picker"}
  picker.style.vertical_align = "center"
  picker.style.horizontal_spacing = 8
  local list = picker.add{type="drop-down", name="rpg_list", items=items, selected_index=index}
  list.style.width = 364
  picker.add{type="sprite-button", name="rpg_trash", sprite="utility/trash",
    style="tool_button_red", tooltip={"rpg.delete"}, enabled=index>1}
  picker.style.bottom_margin = 4
  list.tags = {names=names}
  local prompt = body.add{type="flow", name="prompt", direction="vertical", visible=false}
  local question = prompt.add{type="label", name="question"}
  question.style.width = 400
  question.style.single_line = false
  question.style.font_color = {1,0.75,0.45}
  local actions = prompt.add{type="flow", direction="horizontal"}
  actions.add{type="button", name="rpg_keep", caption={"gui.cancel"}}
  actions.add{type="button", name="rpg_delete", style="red_button", caption={"rpg.delete"}}
  body.add{type="label", name="rpg_label", style="heading_2_label", caption={"rpg.name"}, visible=index == 1}
  local field = body.add{type="textfield", name="rpg_name"}
  field.style.width = 400
  field.visible = index == 1
  body.add{type="line", direction="horizontal"}
  local append = storage.append and storage.append[p.index] or false
  local check = body.add{type="checkbox", name="rpg_append", state=append, caption={"rpg.append"}}
  check.style.top_margin = 4
  check.style.bottom_margin = 6
  local note = body.add{type="flow", name="note", direction="horizontal"}
  note.style.vertical_align = "center"
  local icon = note.add{type="sprite", name="warning", sprite="utility/warning_icon", visible=not append}
  icon.style.size = 24
  icon.style.stretch_image_to_widget_size = true
  note.style.horizontal_spacing = 8
  local hint = note.add{type="label", name="hint", caption={append and "rpg.keep" or "rpg.hint"}}
  hint.style.single_line = false
  hint.style.width = 364
  local divider = body.add{type="line",direction="horizontal"}
  divider.style.top_margin = 8
  divider.style.bottom_margin = 8
  local panel = body.add{type="flow", name="panel", direction="vertical"}
  local toggle = panel.add{type="button", name="rpg_smart", style="button",
    auto_toggle=true, toggled=placement.enabled(p.index), caption={"rpg.smart"}}
  toggle.style.width = 400
  local coverage = placement.coverage(p.index)
  local mode = panel.add{type="drop-down", name="rpg_priority",
    items={{"rpg.length"},{"rpg.area"}}, selected_index=coverage and 2 or 1}
  mode.style.width = 400
  mode.style.top_margin = 6
  local help = panel.add{type="label", name="help", caption=placement.help(coverage)}
  help.style.width = 400
  help.style.single_line = false
  help.style.top_margin = 4
  local row = frame.add{type="flow", direction="horizontal", style="dialog_buttons_horizontal_flow"}
  row.style.horizontally_stretchable = true
  row.add{type="button", name="rpg_cancel", caption={"gui.cancel"}, style="back_button"}
  row.add{type="empty-widget"}.style.horizontally_stretchable = true
  row.add{type="button", name="rpg_apply", caption={"rpg.apply"}, style="confirm_button"}
  frame.force_auto_center()
  p.opened = frame
  if field.visible then field.focus() end
end

local function confirm(p)
  local frame = p.gui.screen[window]
  if not frame then return end
  local body = frame.body or frame
  if body.prompt and body.prompt.visible then return end
  local list = (body.picker or body).rpg_list
  local name
  if list.selected_index == 1 then
    name = body.rpg_name.text:match("^%s*(.-)%s*$")
    if name == "" then
      p.print({"rpg.empty"})
      return body.rpg_name.focus()
    end
    p.force.create_logistic_group(name, kind)
  else
    name = list.tags.names[list.selected_index - 1]
  end
  if not p.force.get_logistic_group(name, kind) then
    p.print({"rpg.missing"})
    return close(p)
  end
  if not (p.cursor_stack and p.clear_cursor()) then return p.print({"rpg.busy"}) end
  local append = body.rpg_append and body.rpg_append.state or false
  close(p)
  if not p.cursor_stack.set_stack{name="rpg-tool", count=1} then return p.print({"rpg.busy"}) end
  storage[p.index] = name
  storage.append = storage.append or {}
  storage.append[p.index] = append
  p.print({"rpg.ready", name})
end

script.on_event("rpg-confirm", function(e)
  local p = game.get_player(e.player_index)
  local frame = p.gui.screen[window]
  if frame and p.opened == frame then confirm(p) end
end)

script.on_event(defines.events.on_lua_shortcut, function(e)
  if e.prototype_name == "rpg-choose" then show(game.get_player(e.player_index)) end
end)

script.on_event(defines.events.on_runtime_mod_setting_changed, function(e)
  if e.setting~="rpg-range-multiplier" and e.setting~="rpg-range-cap" then return end
  for _,p in pairs(game.connected_players) do
    local frame = p.gui.screen[window]
    local panel = frame and (frame.body.panel or frame.panel)
    if panel then panel.help.caption = placement.help(placement.coverage(p.index)) end
  end
end)

script.on_event(defines.events.on_gui_selection_state_changed, function(e)
  if e.element.name == "rpg_priority" then
    local coverage = e.element.selected_index == 2
    placement.set_coverage(e.player_index, coverage)
    e.element.parent.help.caption = placement.help(coverage)
    return
  end
  if e.element.name ~= "rpg_list" then return end
  local body = game.get_player(e.player_index).gui.screen[window].body
  if body.picker then
    body.picker.rpg_trash.enabled = e.element.selected_index > 1
    body.prompt.visible = false
  end
  local field = body.rpg_name
  field.visible = e.element.selected_index == 1
  body.rpg_label.visible = field.visible
  if field.visible then field.focus() end
end)

script.on_event(defines.events.on_gui_checked_state_changed, function(e)
  if e.element.name ~= "rpg_append" then return end
  local note = e.element.parent.note
  note.warning.visible = not e.element.state
  note.hint.caption = {e.element.state and "rpg.keep" or "rpg.hint"}
end)

-- Factorio copies shared requests into local sections when a group is
-- deleted. Clear the shared filters while the sections are still linked.
local function delete_group(force, name)
  local function clear(ports)
    for _,port in pairs(ports) do
      local sections=port.get_logistic_sections()
      if sections then
        for _,section in ipairs(sections.sections) do
          if section.is_manual and section.group==name then
            section.filters={}
            return true
          end
        end
      end
    end
  end
  for _,surface in pairs(game.surfaces) do
    if clear(surface.find_entities_filtered{force=force,type="roboport"})
      or clear(surface.find_entities_filtered{force=force,ghost_type="roboport"}) then break end
  end
  force.delete_logistic_group(name,kind)
end

local function delete_action(p, action)
  local body = p.gui.screen[window].body
  local list = body.picker.rpg_list
  local name = list.tags.names[list.selected_index-1]
  if not name or action=="rpg_keep" then
    body.prompt.visible = false
    return
  end
  if action=="rpg_trash" then
    body.prompt.question.caption = {"rpg.question",name}
    body.prompt.tags = {group=name, force=p.force.index}
    body.prompt.visible = true
    return
  end
  if not body.prompt.visible or body.prompt.tags.group~=name
      or body.prompt.tags.force~=p.force.index then return end
  if p.force.get_logistic_group(name,kind) then
    delete_group(p.force,name)
    p.print({"rpg.deleted",name})
  end
  if storage[p.index]==name then storage[p.index]=nil end
  close(p)
  show(p)
end

script.on_event(defines.events.on_gui_click, function(e)
  if e.element.name=="rpg_trash" or e.element.name=="rpg_keep" or e.element.name=="rpg_delete" then
    return delete_action(game.get_player(e.player_index), e.element.name)
  end
  if e.element.name == "rpg_smart" then
    placement.set(e.player_index, e.element.toggled)
    game.get_player(e.player_index).print({e.element.toggled and "rpg.on" or "rpg.off"})
  elseif e.element.name == "rpg_cancel" then close(game.get_player(e.player_index))
  elseif e.element.name == "rpg_apply" then confirm(game.get_player(e.player_index)) end
end)

script.on_event(defines.events.on_gui_confirmed, function(e)
  if e.element.name == "rpg_name" then confirm(game.get_player(e.player_index)) end
end)

script.on_event(defines.events.on_gui_closed, function(e)
  if e.element and e.element.valid and e.element.name == window then
    close(game.get_player(e.player_index))
  end
end)

script.on_event(defines.events.on_player_removed, function(e)
  placement.set_coverage(e.player_index, false)
  placement.set(e.player_index, false)
  storage[e.player_index] = nil
  if storage.append then storage.append[e.player_index] = nil end
end)

local function assign(port, name, append)
  local sections = port.get_logistic_sections()
  if not sections then return false end
  local keep
  for _, section in ipairs(sections.sections) do
    if section.is_manual and section.group ~= "" then
      if section.group == name then
        if append then return true end
        keep = section
        break
      end
      keep = section
    end
  end
  if append then return sections.add_section(name) ~= nil end
  if not keep then keep = sections.add_section(name) end
  if not keep then return false end
  if keep.group ~= name then
    keep.group = name
    keep.multiplier = 1
  end
  keep.active = true
  local index = keep.index
  for i = sections.sections_count, 1, -1 do
    local section = sections.get_section(i)
    if i ~= index and section.is_manual then
      if not sections.remove_section(i) then return false end
    end
  end
  return true
end

script.on_event({defines.events.on_player_selected_area, defines.events.on_player_alt_selected_area}, function(e)
  if e.item ~= "rpg-tool" then return end
  local p = game.get_player(e.player_index)
  local name = storage[p.index]
  if not name or not p.force.get_logistic_group(name, kind) then
    return p.print({"rpg.missing"})
  end
  local count, failed = 0, 0
  local append = storage.append and storage.append[p.index]
  for _, port in ipairs(e.entities) do
    if port.valid and port.type == "roboport" and port.force == p.force then
      if assign(port, name, append) then count = count+1 else failed = failed+1 end
    end
  end
  p.print({"rpg.done", name, count})
  if failed > 0 then p.print({"rpg.failed", failed}) end
end)
