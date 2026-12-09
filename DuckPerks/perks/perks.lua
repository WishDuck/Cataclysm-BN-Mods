-- Skill Id List
local survival_skill = SkillId.new("survival")
local rifle_skill = SkillId.new("rifle")
local shotgun_skill = SkillId.new("shotgun")

-- Local Perk Id List
local perk_cat_finder = PerkId.new("duck_perk_cat_finder")
local perk_long_shot = PerkId.new("duck_perk_long_shot")
local perk_scattered_shots = PerkId.new("duck_perk_scattered_shots")

return {
  -- Minor perks
  {
    id = perk_cat_finder,
    condition_string = locale.gettext("Requires Survival Level 5 and Perception 10"),
    condition = function(character) return character:get_skill_level(survival_skill) >= 5 and character:get_per() >= 10 end,
  },
  -- Major Perks
  {
    id = perk_long_shot,
    major = true,
    condition_string = locale.gettext("Requires Rifles Level 8"),
    condition = function(character) return character:get_skill_level(rifle_skill) >= 8 end,
  },
  {
    id = perk_scattered_shots,
    major = true,
    condition_string = locale.gettext("Requires Shotgun Level 8"),
    condition = function(character) return character:get_skill_level(shotgun_skill) >= 8 end,
  },
}
