-- Local Perk Id List
local perk_speedy_dex = PerkId.new("duck_perk_speedy_dex")
local perk_crafty_int = PerkId.new("duck_perk_crafty_int")
local perk_presentient_per = PerkId.new("duck_perk_presentient_per")

-- All of these perks are major
---@type unfinalized_perk_data[]
local ret = {
  {
    id = perk_speedy_dex,
    condition_string = locale.gettext(
      'Has 8 dexterity and does not have "Crafty Intelligence" or "Presentient Perception" perks.'
    ),
    condition = function(character)
      return not character:has_perk(perk_crafty_int)
        and not character:has_perk(perk_presentient_per)
        and character:get_dex() >= 8
    end,
    major = true,
  },
  {
    id = perk_crafty_int,
    condition_string = locale.gettext(
      'Has 8 intelligence and does not have "Speedy Dexterity" or "Presentient Perception" perks.'
    ),
    condition = function(character)
      return not character:has_perk(perk_speedy_dex)
        and not character:has_perk(perk_presentient_per)
        and character:get_int() >= 8
    end,
    major = true,
  },
  {
    id = perk_presentient_per,
    condition_string = locale.gettext(
      'Has 8 perception and does not have "Crafty Intelligence" or "Speedy Dexterity" perks.'
    ),
    condition = function(character)
      return not character:has_perk(perk_crafty_int)
        and not character:has_perk(perk_speedy_dex)
        and character:get_per() >= 8
    end,
    major = true,
  },
}

return ret
