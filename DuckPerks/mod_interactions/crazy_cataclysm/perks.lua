-- Local Perk Id List
---@type PerkId[]
local wishstealer_perks = {
  PerkId.new("duck_perk_wishstealer_luck"),
  PerkId.new("duck_perk_wishstealer_friends"),
  PerkId.new("duck_perk_wishstealer_invisibility"),
}

---@param character Character
---@return int
local get_next_wishstealer_req = function(character)
  local perk_count = 0
  for _, wishstealer_perk in ipairs(wishstealer_perks) do
    if character:has_perk(wishstealer_perk) then perk_count = perk_count + 1 end
  end
  return math.floor(2 ^ (perk_count + 1))
end

---@param character Character
---@return string
local get_wishstealer_condition =
  function(character) return string.format(locale.gettext("Source %s wishes"), get_next_wishstealer_req(character)) end

---@type unfinalized_perk_data[]
local res = {}

local kill_count_params = {
  mon_ids = { MonsterTypeId.new("mon_duck_of_wishes") },
}

for i, wishstealer_perk in ipairs(wishstealer_perks) do
  res[i] = {
    id = wishstealer_perk,
    major = true,
    condition_string = get_wishstealer_condition,
    condition = function(character)
      kill_count_params.who = character
      return gapi.get_kill_count(kill_count_params) >= get_next_wishstealer_req(character)
    end,
  }
end

return res
