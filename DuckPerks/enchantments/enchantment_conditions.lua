local ench_cond = {}
-- Moon Phases
-- Current moon phase enum
local moon_phase
-- Any of moon phase condition
ench_cond.add_multi_moon_phase_condition = function(id, phase_enum_list)
  local cond = {}
  cond.global = function()
    for i, phase_enum in ipairs(phase_enum_list) do
      if phase_enum == moon_phase then return true end
    end
    return false
  end
  game.add_lua_condition(id, cond)
end
-- One moon phase condition
ench_cond.add_moon_phase_condition = function(id, phase_enum)
  local cond = {}
  cond.moon_phase = moon_phase
  cond.global = function() return moon_phase == phase_enum end
  game.add_lua_condition(id, cond)
end

-- Called every 30 minutes and on every game load
ench_cond.moon_phase_update = function() moon_phase = gapi.current_turn():moon_phase() end

---@param who Character
---@param item Item
-- NOTES: This will likely need to be updated somehow
--        if multiwield is ever implemented
ench_cond.weapon_category_clear = function(who, item)
  local weap_cats = item:weapon_categories()
  for ii, cat in ipairs(weap_cats) do
    -- I.E. DUCK_WEAPON_CAT_SHOTGUNS
    who:remove_value("DUCK_WEAPON_CAT_" .. cat:str())
  end
  who:remove_value("DUCK_WEAPON_FLAG_MESSY")
  who:set_value("DUCK_WEAPON_CAT_NONE", "TRUE")
end

local flag_MESSY = JsonFlagId.new("MESSY")

---@param who Character
---@param item Item
-- NOTES: This will likely need to be updated somehow
--        if multiwield is ever implemented
ench_cond.weapon_category_update = function(who, item)
  local weap_cats = item:weapon_categories()
  for _, cat in ipairs(weap_cats) do
    -- I.E. DUCK_WEAPON_CAT_SHOTGUNS
    who:set_value("DUCK_WEAPON_CAT_" .. cat:str(), "TRUE")
  end
  if item:has_flag(flag_MESSY) then
    -- Doing this for each flag is likely expensive
    -- Just do it for the current ones
    who:set_value("DUCK_WEAPON_FLAG_MESSY", "TRUE")
  end
  if #weap_cats == 0 then who:set_value("DUCK_WEAPON_CAT_NONE", "TRUE") end
end

ench_cond.init_sleepy_condition = function()
  local cond = {}
  -- TODO: Make this character based instead of based off what the avatar is wielding
  cond.character = function(params)
    -- 190 is tired, give it a bit before that
    return params.guy:get_fatigue() < 150
  end
  game.add_lua_condition("duck_sleepy", cond)
end

ench_cond.init_near_elec_condition = function()
  local cond = {}
  cond.character = function(params)
    local mons = gapi.get_monsters_if({
      ["flags"] = { MonsterFlag.ELECTRIC },
      ["within_range_of"] = { ["range"] = 10, ["monsters"] = { params.guy } },
      ["limit"] = 1,
    })
    return (mons and #mons > 0)
  end
  game.add_lua_condition("duck_near_electricity", cond)
end

local current_ally_count = 0

ench_cond.ally_count_update = function()
  current_ally_count = 0
  for _, npc in ipairs(gapi.get_all_npcs()) do
    if npc:is_player_ally() then current_ally_count = current_ally_count + 1 end
  end
end

ench_cond.init_no_allies_condition = function()
  local cond = {}
  cond.character = function(params) return current_ally_count == 0 end
  game.add_lua_condition("duck_no_allies", cond)
end

ench_cond.init_stylish_condition = function(id, count)
  local cond = {}
  cond.character = function(params) return stylish_count >= count end
  game.add_lua_condition(id, cond)
end

return ench_cond
