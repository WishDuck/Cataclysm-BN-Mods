local mod = game.mod_runtime[game.current_mod]
mod.ench = require("enchantments/enchantment")
local util = require("utilities")
local perk_level = require("level")
local debugmsg = gdebug.debugmsg
local debug_trait = MutationBranchId.new("DUCK_DEBUG_ALLTRAITS")
local menu_perk = PerkId.new("duck_perk_menu_opener")

local perk_lists_dirty = true
---@type finalized_perk_data[]
local basic_perks = {}
---@type finalized_perk_data[]
local major_perks = {}

-- Perk population

-- Populate `basic_perks` and `major_perks`
-- They can be extended by other mods at any time, but for this mod they are expected to all be loaded now.

-- Perk is a perk object
-- Debug name is a string
---@param debug_name string
---@param perk unfinalized_perk_data
---@return finalized_perk_data?
local function finalize_perk(perk, debug_name)
  if perk.id == nil or not perk.id:is_valid() then
    debugmsg(
      string.format(
        "Invalid perk given; Lacks a valid id; Perk %s from %s/%s",
        tostring(perk.id),
        game.current_mod,
        debug_name
      )
    )
    return nil
  end
  if
    perk.condition_string == nil
    or (type(perk.condition_string) ~= "string" and type(perk.condition_string) ~= "function")
  then
    debugmsg(
      string.format("Invalid perk given; Lacks a condition string; Perk from %s/%s", game.current_mod, debug_name)
    )
    return nil
  end
  if perk.condition == nil or type(perk.condition) ~= "function" then
    debugmsg(
      string.format("Invalid perk given; Lacks a condition string; Perk from %s/%s", game.current_mod, debug_name)
    )
    return nil
  end
  return {
    id = perk.id,
    condition_string = perk.condition_string,
    condition = perk.condition,
    show_if_condition_false = perk.show_if_condition_false ~= false,
    description = perk.description or "",
    has_description = perk.description ~= "",
    major = perk.major == true,
  }
end

-- Perk list is a list of unfinalized perks
-- Debug name is a string used if they are maldefined
---@param perk_list unfinalized_perk_data[]
---@param debug_name string
mod.add_perks = function(perk_list, debug_name)
  for _, perk in ipairs(perk_list) do
    local finalized_perk = finalize_perk(perk, debug_name)
    if finalized_perk ~= nil then
      perk_lists_dirty = true
      if finalized_perk.major then
        table.insert(major_perks, finalized_perk)
      else
        table.insert(basic_perks, finalized_perk)
      end
    end
  end
end

-- The actual perk additions
mod.add_perks(require("ported/standing_storm"), "standing_storm")
mod.add_perks(require("ported/bombastic_slacks"), "bombastic_slacks")
mod.add_perks(require("perks/chaosvolt"), "chaosvolt")
if util.has_active_mod("crazy_cataclysm") then
  mod.add_perks(require("mod_interactions/crazy_cataclysm/perks"), "crazycata")
end

-- Perk Selection UI
local perk_exp_var = "DUCK_PERK_EXP" -- EXP you have in total
local perk_level_var = "DUCK_PERK_LEVEL" -- Current Perk Level
local basic_perks_var = "DUCK_BASIC_PERKS" -- Number of basic perks that can be gained
local basic_perks_total_var = "DUCK_BASIC_PERKS_TOTAL" -- Number of basic perks in total
local major_perks_var = "DUCK_MAJOR_PERKS" -- Number of major perks that can be gained
local major_perks_total_var = "DUCK_MAJOR_PERKS_TOTAL" -- Number of major perks in total

-- Menu for choosing perks
mod.perk_menu = function(who)
  local keep_open = true
  if perk_lists_dirty then
    table.sort(basic_perks, function(a, b) return a.id:obj():get_name() < b.id:obj():get_name() end)
    table.sort(major_perks, function(a, b) return a.id:obj():get_name() < b.id:obj():get_name() end)
    perk_lists_dirty = false
  end
  while keep_open do
    local exp = util.get_char_value_num(who, perk_exp_var, 0)
    local level = util.get_char_value_num(who, perk_level_var, 0)
    local exp_to_next = perk_level.exp_to_next_level(exp, level)
    local basic_perks_left = util.get_char_value_num(who, basic_perks_var, 0)
    local basic_perks_total = util.get_char_value_num(who, basic_perks_total_var, 0)
    local major_perks_left = util.get_char_value_num(who, major_perks_var, 0)
    local major_perks_total = util.get_char_value_num(who, major_perks_total_var, 0)

    local ui = UiList.new()
    ui:title(locale.gettext("Perks"))

    local info_text = ""
      .. string.format(locale.gettext("Level: %s\n"), level)
      .. string.format(locale.gettext("Exp to next level: %s\n"), exp_to_next)
      .. string.format(locale.gettext("Basic Perks Chosen: %s/%s\n"), basic_perks_left, basic_perks_total)
      .. string.format(locale.gettext("Major Perks Chosen: %s/%s\n"), major_perks_left, major_perks_total)
    ui:text(info_text)

    local menu_items = {}

    table.insert(menu_items, {
      text = locale.gettext("Manage Basic Perks"),
      action = "basic_perks",
    })
    table.insert(menu_items, {
      text = locale.gettext("Manage Major Perks"),
      action = "major_perks",
    })
    table.insert(menu_items, {
      text = locale.gettext("Close"),
      action = "close",
    })

    for i, item_entry in ipairs(menu_items) do
      ui:add(i, item_entry.text)
    end

    local choice = ui:query()
    if choice > 0 and choice <= #menu_items then
      local chosen = menu_items[choice]
      if not chosen or chosen.action == "close" then
        break
      elseif chosen.action == "basic_perks" then
        local res = mod.select_perks(
          who,
          basic_perks,
          basic_perks_left,
          basic_perks_total,
          locale.gettext("Basic Perk Selection")
        )
        if res then util.mod_char_value_num(who, basic_perks_var, -1) end
      elseif chosen.action == "major_perks" then
        local res = mod.select_perks(
          who,
          major_perks,
          major_perks_left,
          major_perks_total,
          locale.gettext("Major Perk Selection")
        )
        if res then util.mod_char_value_num(who, major_perks_var, -1) end
      end
    else
      break
    end
  end
end

mod.select_perks = function(who, perk_list, perks_left, perks_total, title)
  local ui = UiList.new()
  ui:title(title)
  ui:desc_enabled(true)

  local info_text = ""
    .. string.format(locale.gettext("Perks To Chose: %s\n"), perks_left)
    .. string.format(locale.gettext("Total Perks: %s\n"), perks_total)
  ui:text(info_text)

  for i, perk in ipairs(perk_list) do
    if not who:has_perk(perk.id) then
      local passes = perk.condition(who)
      if passes or perk.show_if_condition_false then
        local desc
        if type(perk.condition_string) == "string" then
          desc = perk.condition_string .. "\n"
        else
          desc = perk.condition_string(who) .. "\n"
        end

        local name = perk.id:obj():get_name()
        if passes then
          desc = util.color_good(desc)
        else
          desc = util.color_bad(desc)
          name = util.color_bad(name)
        end
        -- if perk.has_description then
        --   desc = desc .. perk.description
        -- else
        desc = desc .. perk.id:obj():get_description()
        -- end

        ui:add_w_desc(i, name, desc)
      end
    end
  end
  local choice = ui:query()

  if choice > 0 and choice <= #perk_list then
    local chosen = perk_list[choice]
    if not chosen then return end

    if not who:has_trait(debug_trait) then
      if not chosen.condition(who) then
        util.popup(locale.gettext("You do not meet the requirements for this perk"))
        return false
      end

      if perks_left <= 0 then
        util.popup(locale.gettext("You have insufficient perk points to choose this perk"))
        return false
      end

      if who:has_perk(chosen.id) then
        util.popup(locale.gettext("You already have this perk. This should never be displayed"))
        return false
      end
    end

    who:add_perk(chosen.id)
    return true
  end
  return false
end

-- Give the perk for opening the menu
mod.on_game_load = function()
  local player = gapi.get_avatar()

  if not player:has_perk(menu_perk) then
    player:add_perk(menu_perk)
    util.popup(
      locale.gettext(
        "To access the perk selection menu, hit activate, then there will be an open perk menu item. Use it!"
      )
    )
  end
  mod.ench_cond.moon_phase_update()
end

mod.open_perks_menu = function(params)
  mod.perk_menu(params.user)
  return 0
end

-- Exp gain
mod.on_monster_killed = function(params)
  local killer = params.killer
  local monster = params.mon

  if not killer or not monster then return end

  local player = killer:as_character()
  if not player then return end

  local monster_hp = monster:get_hp_max()
  local xp = util.get_char_value_num(player, perk_exp_var, 0)
  local level = util.get_char_value_num(player, perk_level_var, 0)
  local hp_per_level = gapi.get_option_int("DUCK_DUCKPERKS_HP_PER_EXP")
  local xp_gain = math.max(1, math.floor(monster_hp / hp_per_level))
  local next_level_xp = perk_level.exp_to_next_level(xp, level)
  if xp_gain >= next_level_xp then
    if ((level + 1) % 7) == 0 then
      util.mod_char_value_num(player, major_perks_var, 1)
      util.mod_char_value_num(player, major_perks_total_var, 1)
    else
      util.mod_char_value_num(player, basic_perks_var, 1)
      util.mod_char_value_num(player, basic_perks_total_var, 1)
    end
    util.mod_char_value_num(player, perk_level_var, 1)
  end
  util.mod_char_value_num(player, perk_exp_var, xp_gain)
end

-- Enchantment conditions
mod.ench_cond = require("enchantments/enchantment_conditions")

-- Moon Phase Conditions
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_new", MoonPhase.MOON_NEW)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_waxing_crescent", MoonPhase.MOON_WAXING_CRESCENT)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_half_moon_waxing", MoonPhase.MOON_HALF_MOON_WAXING)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_waxing_gibbous", MoonPhase.MOON_WAXING_GIBBOUS)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_full", MoonPhase.MOON_FULL)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_waning_gibbous", MoonPhase.MOON_WANING_GIBBOUS)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_half_moon_waning", MoonPhase.MOON_HALF_MOON_WANING)
mod.ench_cond.add_moon_phase_condition("duck_moon_phase_waning_crescent", MoonPhase.MOON_WANING_CRESCENT)

local waxing_phases = { MoonPhase.MOON_WAXING_CRESCENT, MoonPhase.MOON_HALF_MOON_WAXING, MoonPhase.MOON_WAXING_GIBBOUS }
local waning_phases = { MoonPhase.MOON_WANING_CRESCENT, MoonPhase.MOON_HALF_MOON_WANING, MoonPhase.MOON_WANING_GIBBOUS }
mod.ench_cond.add_multi_moon_phase_condition("duck_moon_phase_waxing", waxing_phases)
mod.ench_cond.add_multi_moon_phase_condition("duck_moon_phase_waning", waning_phases)

-- Wielded Conditions
mod.ench_cond.add_weapon_cat_condition("duck_wielded_shotgun", "SHOTGUNS")
mod.ench_cond.add_weapon_cat_condition("duck_wielded_pistol", "PISTOLS")
mod.ench_cond.add_weapon_cat_condition("duck_wielded_dueling_swords", "DUELING_SWORDS")
mod.ench_cond.add_weapon_cat_condition("duck_wielded_none", "NONE")

-- Misc Conditions
mod.ench_cond.init_sleepy_condition()
mod.ench_cond.init_near_elec_condition()
mod.ench_cond.init_no_allies_condition()

-- Character Values
mod.char_val = require("enchantments/character_value")

-- Loading other files
require("effects/consume")
require("effects/on_wake")
require("effects/closetland")
