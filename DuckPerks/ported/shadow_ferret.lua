local util = require("utilities")
local perk_level_var = "DUCK_PERK_LEVEL"

-- Mutation Id List
local melee_skill = SkillId.new("melee")
local gun_skill = SkillId.new("gun")
local cutting_skill = SkillId.new("cutting")

-- Local Perk Id List
local perk_surgical_strikes = PerkId.new("duck_perk_surgical_strikes")
local perk_chainsaw = PerkId.new("duck_perk_chainsaw")

-- External Perk Id List
local perk_bloody_mess = PerkId.new("duck_perk_bloody_mess")

-- All of these perks are minor
---@type unfinalized_perk_data[]
local ret = {
  {
    id = perk_surgical_strikes,
    condition_string = locale.gettext('Cannot have "Bloody Mess". Melee or Marksmanship at 5.'),
    condition = function(character)
      return not character:has_perk(perk_bloody_mess)
        and (character:get_skill_level(melee_skill) >= 5 or character:get_skill_level(gun_skill) >= 5)
    end,
  },
  {
    id = perk_chainsaw,
    condition_string = locale.gettext("Requires strength 12 and cutting 5"),
    condition = function(character) return character:get_skill_level(cutting_skill) >= 5 and character:get_str() >= 12 end,
  },
}

return ret
