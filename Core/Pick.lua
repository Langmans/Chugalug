local _, ns = ...

-- Which of what you carry goes in which place, and how low you must be for each. In combat the game hides your
-- health and mana, so nothing here compares: every item gets a band from one share of your health or mana to
-- another, and the game itself says whether you are in it (Icons.lua).

---@type Addon
local Addon = ns

-- The places in their order: what you want back, and which cooldown. Potions share one, all the rest another.
---@type AddonPlace[]
Addon.PLACES = {
    { key = "health", gives = "health", group = "potion" },
    { key = "healthstone", gives = "health", group = "stone" },
    { key = "mana", gives = "mana", group = "potion" },
    { key = "manastone", gives = "mana", group = "stone" },
}

-- The kinds of ITEMS in the options' order.
Addon.KINDS = { "potion", "draught", "discolored", "sleep", "wildvine", "healthstone", "gem", "rune", "root" }

local MOST_BANDS = 3 -- the strongest that many of a place take part
local BATTLEGROUND = "pvp"
local MANA = Enum.PowerType.Mana

-- The most you can have, as last read: the game may hide it.
---@type table<string, number>
local most = { health = 0, mana = 0 }

---Reads the most you can have.
local function ReadMost()
    local health, mana = UnitHealthMax("player"), UnitPowerMax("player", MANA)
    if not issecretvalue(health) then most.health = health end
    if not issecretvalue(mana) then most.mana = mana end
end

---What an item counts for: the most it can give, or the average.
---@param item AddonItem
---@param gives "health"|"mana"
---@return number?
local function Amount(item, gives)
    local share = item.healthShare
    local range = item.health
    if gives == "mana" then
        share, range = item.manaShare, item.mana
    end
    if share then return share * most[gives] end
    if not range then return nil end
    return Addon.db.profile.when == "average" and (range[1] + range[2]) / 2 or range[2]
end

---Whether you can use an item here, by the settings and your level.
---@param item AddonItem
---@return boolean
local function Allowed(item)
    if not Addon.db.profile.kinds[item.kind] or UnitLevel("player") < item.level then return false end
    if item.kind ~= "draught" then return true end
    local _, instance = IsInInstance()
    return instance == BATTLEGROUND
end

---The share of your health or mana below which an item shows.
---@param amount number
---@param gives "health"|"mana"
---@return number
local function Below(amount, gives)
    local profile = Addon.db.profile
    if profile.when == "percent" then return profile[gives .. "Percent"] / 100 end
    return math.max(1 - amount / most[gives], profile.low / 100)
end

---Puts the strongest few of a place in `bands`, each with the shares between which it shows.
---@param place AddonPlace
---@param bands AddonBand[] filled anew
function Addon:FillBands(place, bands)
    wipe(bands)
    ReadMost()
    local gives = place.gives
    if most[gives] == 0 or not self.db.profile.slots[place.key] then return end
    for _, item in ipairs(self.ITEMS) do
        local amount = item.group == place.group and Allowed(item) and Amount(item, gives)
        local count = amount and C_Item.GetItemCount(item.id) or 0
        if amount and count > 0 then
            bands[#bands + 1] = { item = item, amount = amount, count = count, from = 0, to = 0 }
        end
    end
    ---@param a AddonBand
    ---@param b AddonBand
    table.sort(bands, function(a, b)
        if a.amount ~= b.amount then return a.amount > b.amount end
        return a.item.id < b.item.id
    end)
    -- Each from where the one before it ends; one that would show no sooner than a stronger one is left out.
    local wanted = self.db.profile.pick == "strongest" and 1 or MOST_BANDS
    local from, kept = 0, 0
    for index = 1, #bands do
        local band = bands[index]
        bands[index] = nil
        local to = Below(band.amount, gives)
        if kept < wanted and (to > from or kept == 0) then
            band.from, band.to = from, math.max(to, 0)
            kept, from = kept + 1, band.to
            bands[kept] = band
        end
    end
end

---The share of your health above which you can pay for an item; nil for one that costs none.
---@param item AddonItem
---@return number?
function Addon:PayableFrom(item)
    if not item.cost then return nil end
    return item.cost / math.max(most.health, 1) + self.db.profile.margin / 100
end
