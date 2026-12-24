local mod = game.mod_runtime[game.current_mod]

local flag_FILTHY = JsonFlagId.new("FILTHY")

local flag_CLEAN = JsonFlagId.new("CLEAN")

local clean_activity = ActivityTypeId.new("ACT_CLEAN")

local clothing_morale = MoraleTypeDataId.new("morale_clothing_freshness")

local cleaning_requirement_id = "duck_cleaning_requirement"
local cleaning_requirement_both_id = "duck_cleaning_requirement_both"

---@type MaterialTypeId
local flesh = MaterialTypeId.new("flesh")
-- 5 minutes
---@type integer
local time_per_cleaning_charge = 30000

---@type TimeDuration
local minutes_30 = TimeDuration.from_minutes(30)

-- Item Vars
---@type string
local dirty_var = "DUCK_DIRTY"

-- Enchantment values
---@type EnchantmentValueId
local ench_val_DIRTY_MORALE = EnchantmentValueId.new("DUCK_CLOTHING_MORALE_DIRTY")
---@type EnchantmentValueId
local ench_val_NORM_MORALE = EnchantmentValueId.new("DUCK_CLOTHING_MORALE_NORMAL")
---@type EnchantmentValueId
local ench_val_CLEAN_MORALE = EnchantmentValueId.new("DUCK_CLOTHING_MORALE_CLEAN")
---@type EnchantmentValueId
local ench_val_CLOTHING_DIRTY = EnchantmentValueId.new("DUCK_CLOTHING_TIME_DIRTY")

---@param item Item
make_dirty = function(item)
  if item:has_flag(flag_CLEAN) then
    item:unset_flag(flag_CLEAN)
  else
    item:set_flag(flag_FILTHY)
  end
end

---@param ch Character
---@param item Item
---@return integer
clean_morale_mod = function(ch, item)
  if item:has_flag(flag_FILTHY) then
    local base = -15
    return base + math.floor(ch:bonus_from_enchantments(base, ench_val_DIRTY_MORALE))
  elseif item:has_flag(flag_CLEAN) then
    local base = 10
    return base + math.floor(ch:bonus_from_enchantments(base, ench_val_CLEAN_MORALE))
  end
  local base = 0
  return base + math.floor(ch:bonus_from_enchantments(base, ench_val_NORM_MORALE))
end

---@param morale integer
---@return integer
morale_postprocess = function(morale)
  local res = math.floor(math.sqrt(math.abs(morale)) + 0.5)
  if morale < 0 then return res * -1 end
  return res
end

---@param avatar Character
---@return integer
local reset_morale_val = function(avatar)
  local worn_items = avatar:get_worn_items()

  local morale = 0

  for _, item in pairs(worn_items) do
    morale = morale + clean_morale_mod(avatar, item)
  end

  return morale
end

mod.reset_morale_val_exclude = function(params)
  ---@type Character
  local avatar = params.who
  ---@type Item
  local item = params.item
  local morale = reset_morale_val(avatar)

  if avatar:is_worn(item) then morale = morale - clean_morale_mod(avatar, item) end

  morale = morale_postprocess(morale)

  avatar:rem_morale(clothing_morale)
  avatar:add_morale(clothing_morale, morale, morale, minutes_30, minutes_30, false)
end

mod.reset_morale_val_include = function(params)
  ---@type Character
  local avatar = params.who
  ---@type Item
  local item = params.item
  local morale = reset_morale_val(avatar)

  if not avatar:is_worn(item) then morale = morale + clean_morale_mod(avatar, item) end

  morale = morale_postprocess(morale)

  avatar:rem_morale(clothing_morale)
  avatar:add_morale(clothing_morale, morale, morale, minutes_30, minutes_30, false)
end

mod.give_morale_and_sweat = function()
  local avatar = gapi:get_avatar()
  local worn_items = avatar:get_worn_items()
  ---@type integer
  local morale = 0

  ---@type integer
  local dirty_mod = 1
  dirty_mod = dirty_mod + math.floor(avatar:bonus_from_enchantments(dirty_mod, ench_val_CLOTHING_DIRTY))
  local do_dirty = gapi.get_option_bool("DUCK_FILTHYCLOTHING_REDIRTY_CLOTHING")
  ---@type integer
  local min_rate = 24
  ---@type integer
  local max_rate = 1024
  if do_dirty then
    min_rate = gapi.get_option_int("DUCK_FILTHYCLOTHING_DIRTY_RATE_MIN")
    max_rate = gapi.get_option_int("DUCK_FILTHYCLOTHING_DIRTY_RATE_MAX")
  end
  for _, item in pairs(worn_items) do
    if do_dirty then
      local dirtiness = item:get_var_num(dirty_var, 0)
      if gapi.rng(min_rate, max_rate) <= dirtiness then
        make_dirty(item)
        dirtiness = 0
      else
        dirtiness = dirtiness + dirty_mod
      end
      item:set_var_num(dirty_var, dirtiness)
    end
    morale = morale + clean_morale_mod(avatar, item)
  end

  morale = morale_postprocess(morale)

  avatar:rem_morale(clothing_morale)
  avatar:add_morale(clothing_morale, morale, morale, minutes_30, minutes_30, false)
end

mod.make_clothing_dirty = function(info)
  if info["mon"]:made_of(flesh) then
    local position = info["mon"]:get_pos_ms()
    local items = gapi.get_map():get_items_at(position):as_item_stack():items()
    for _, item in pairs(items) do
      if item:is_armor() then make_dirty(item) end
    end
  end
end

mod.add_dirty = function(worn_items, dirty_mod)
  for _, item in pairs(worn_items) do
    local dirtiness = item:get_var_num(dirty_var, 0)
    dirtiness = dirtiness + dirty_mod
    item:set_var_num(dirty_var, dirtiness)
  end
end

mod.add_effect_dirty = function(info)
  if not gapi.get_option_bool("DUCK_FILTHYCLOTHING_REDIRTY_CLOTHING_COMBAT") then return end
  local effect_id = info.effect:get_id():str()
  -- TODO: Add `teargas` and `smoke` compat when not inhaling it.
  -- Maybe TODO: Make it only effect outermost layer / worn item on spot
  if effect_id == "smoke" or effect_id == "teargas" then
    mod.add_dirty(info.char:get_worn_items(), 3)
  elseif effect_id == "boomered" or effect_id == "slimed" or effect_id == "corroding" or effect_id == "fetid_goop" then
    mod.add_dirty(info.char:get_worn_items(), 5)
  elseif effect_id == "webbed" or effect_id == "spores" then
    mod.add_dirty(info.char:get_worn_items(), 1)
  elseif effect_id == "bite" or effect_id == "bleed" or effect_id == "grabbed" then
    mod.add_dirty(info.char:get_worn_items(), 2)
  end
end

---@param error string Title for UI list to display
---@param desc string Extended description for UI list to display
present_error = function(error, desc)
  local ui_error = UiList.new()
  ui_error:title_color(Color.c_white)
  ui_error:border_color(Color.c_white)
  ui_error:desc_enabled(true)
  ui_error:text(error)
  ui_error:add_w_desc(0, locale.gettext("Continue"), desc)
  ui_error:add_w_desc(1, locale.gettext("Quit"), desc)
  local query = ui_error:query()
  return query
end

---@param item Item
---@return integer
get_cleaning_charges = function(item) return math.ceil(item:volume(true):to_milliliter() / 500) end

---@return RequirementData
get_base_cleaning_requirement = function()
  local do_dirty = gapi.get_option_bool("DUCK_FILTHYCLOTHING_CLEAN_WITH_DIRTY_WATER")
  if do_dirty then
    return requirements.get(cleaning_requirement_both_id)
  else
    return requirements.get(cleaning_requirement_id)
  end
end

---@return RequirementData
get_cleaning_requirements = function(item)
  local requirement = get_base_cleaning_requirement()
  if requirement == nil then
    gdebug.debugmsg("Somehow the cleaning requirement `duck_cleaning_requirement` was invalid")
    return RequirementData.new()
  else
    return requirement * get_cleaning_charges(item)
  end
end

---@return RequirementData
get_bulk_cleaning_requirements = function()
  local requirement = get_base_cleaning_requirement()
  if requirement == nil then
    gdebug.debugmsg("Somehow the cleaning requirement `duck_cleaning_requirement` was invalid")
    return RequirementData.new()
  else
    return requirement * 50
  end
end

---@type integer
local volume_sum = 0

---@param params bulk_item_params
get_volume_sum_params = function(params)
  if mod.get_cleanable_clothes(params) then volume_sum = volume_sum + math.ceil(params.item:volume(true):to_liter()) end
end

---@param params bulk_item_params
clean_item_params = function(params)
  if mod.get_cleanable_clothes(params) then clean_item(params.item) end
end

---@param item Item
clean_item = function(item)
  if item:is_armor() then item:set_flag(flag_CLEAN) end
  item:unset_flag(flag_FILTHY)
end

---@param params bulk_item_params
mod.get_cleanable_clothes = function(params)
  local item = params.item
  return (item:is_armor() and (not item:has_flag(flag_CLEAN))) or item:has_flag(flag_FILTHY)
end

---@param params ItemUseParams
mod.wash = function(params)
  local user = params.user
  local item = params.item
  local cleaning_clothes_params = {}
  cleaning_clothes_params.title = locale.gettext("Clean What?")
  cleaning_clothes_params.failure = locale.gettext("You have nothing to clean.")
  cleaning_clothes_params.check = mod.get_cleanable_clothes

  local cleaning_time = 0
  while true do
    local to_clean = gapi.inv_map_splice(cleaning_clothes_params)

    if to_clean == nil then break end

    local cleaning_requirements = get_cleaning_requirements(item)
    local crafting_inv = user:crafting_inventory()

    if not cleaning_requirements:can_make_with_inventory(crafting_inv) then
      if
        present_error(
          locale.gettext("Insufficient cleaning supplies to clean this item"),
          cleaning_requirements:list_missing()
        ) == 1
      then
        break
      end
    else
      if user:consume_requirement(cleaning_requirements, {}) then
        cleaning_time = cleaning_time + time_per_cleaning_charge * get_cleaning_charges(item)
        clean_item(to_clean)
        user:invalidate_crafting_inventory()
      end
    end
  end
  if cleaning_time ~= 0 then user:assign_activity(clean_activity, cleaning_time, -1, -1, "") end
  return 0
end

mod.bulk_wash = function(params)
  local user = params.user
  local cleaning_requirements = get_bulk_cleaning_requirements()

  -- While this would be very hard to ever reach lets go for it
  -- Maximum load is 50 L
  volume_sum = 0
  local cleaning_params_pre = {}
  cleaning_params_pre.func = get_volume_sum_params
  gapi.map_inv_edit(cleaning_params_pre)

  if volume_sum == 0 then
    present_error(locale.gettext("There are no nearby clothes to clean"), "")
    return
  end

  cleaning_requirements = cleaning_requirements * (math.ceil(volume_sum / 50))

  if
    present_error(
      locale.gettext("Are you sure you want to clean all nearby clothes?"),
      cleaning_requirements:list_all()
    ) == 1
  then
    return
  end

  local crafting_inv = user:crafting_inventory()
  if not cleaning_requirements:can_make_with_inventory(crafting_inv) then
    present_error(
      locale.gettext("Insufficient cleaning supplies to clean this item"),
      cleaning_requirements:list_missing()
    )
  else
    if user:consume_requirement(cleaning_requirements, {}) then
      local cleaning_params = {}
      cleaning_params.func = clean_item_params
      gapi.map_inv_edit(cleaning_params)
    end
  end
  return
end
