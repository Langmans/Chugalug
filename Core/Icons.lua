local _, ns = ...

-- The icons: per place one on top of another for each item that may show there. An icon's alpha is what the game
-- makes of your hidden health or mana on a curve that is 1 within the item's band and 0 outside it. A rune hangs
-- in a frame with such a curve for its price in health. The cooldowns can be read, and decide per place whether
-- there is anything to ask for at all.

---@type Addon
local Addon = ns

local LAYOUT_DELAY = 0.3 -- seconds to gather a burst of changes to the bags or the settings
local NEED_DELAY = 0.2 -- and between two looks at your health and mana
local SHORTEST = 5 -- a shorter cooldown is not the item's own, but that of a wand's shot
local MARGIN = 0.05 -- seconds after which a cooldown is surely over
local MANA = Enum.PowerType.Mana
local EXAMPLE_COUNT = 5

---@type table<string, AddonSlot>
Addon.slots = {}

-- The cooldowns: when each ends, and an item to ask it of.
---@type table<string, AddonGroup>
local groups = {
    potion = { ends = 0, start = 0, length = 0, waiting = false },
    stone = { ends = 0, start = 0, length = 0, waiting = false },
}
local testing, editing = false, false
local layoutWaits, needWaits = false, false
local fighting = false

---@return LuaCurveObject
local function StepCurve()
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    return curve
end

---Makes a curve 1 from one share up to another, and 0 elsewhere.
---@param curve LuaCurveObject
---@param from number
---@param to number
local function SetBand(curve, from, to)
    curve:ClearPoints()
    if from > 0 then curve:AddPoint(0, 0) end
    if from < 1 and to > from then
        curve:AddPoint(from, 1)
        if to < 1 then curve:AddPoint(to, 0) end
    end
end

---@param slot AddonSlot
---@return AddonLayer
local function MakeLayer(slot)
    local gate = CreateFrame("Frame", nil, slot.frame)
    gate:SetAllPoints(slot.frame)
    local face = CreateFrame("Frame", nil, gate, "BackdropTemplate")
    face:SetAllPoints(gate)
    Addon.DrawBox(face)
    local icon = face:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local cooldown = CreateFrame("Cooldown", nil, face, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    cooldown:SetDrawEdge(false)
    cooldown:SetDrawBling(false)
    -- Above the cooldown's shade.
    local over = CreateFrame("Frame", nil, face)
    over:SetAllPoints(face)
    over:SetFrameLevel(cooldown:GetFrameLevel() + 2)
    local count = over:CreateFontString(nil, "OVERLAY")
    count:SetPoint("BOTTOMRIGHT", -2, 2)
    return {
        gate = gate,
        face = face,
        icon = icon,
        cooldown = cooldown,
        count = count,
        need = StepCurve(),
        price = StepCurve(),
        costs = false,
    }
end

---Whether the example shows in place of the real thing.
---@return boolean
local function Example()
    return testing or editing
end

---Gives every icon of a place the alpha that goes with your health or mana now.
---@param slot AddonSlot
local function ShowNeed(slot)
    local health = slot.place.gives == "health"
    for index = 1, #slot.bands do
        local layer = slot.layers[index]
        if health then
            layer.face:SetAlpha(UnitHealthPercent("player", false, layer.need) --[[@as number]])
        else
            layer.face:SetAlpha(UnitPowerPercent("player", MANA, false, layer.need) --[[@as number]])
        end
        if layer.costs then
            layer.gate:SetAlpha(UnitHealthPercent("player", false, layer.price) --[[@as number]])
        end
    end
end

local function ShowNeeds()
    needWaits = false
    if Example() or not Addon.frame:IsShown() then return end
    for _, place in ipairs(Addon.PLACES) do
        local slot = Addon.slots[place.key]
        if slot.frame:IsShown() then ShowNeed(slot) end
    end
end

---A look at your health and mana a little later, once for all changes until then.
local function QueueNeed()
    if needWaits then return end
    needWaits = true
    C_Timer.After(NEED_DELAY, ShowNeeds)
end

---Shows a place when its cooldown lets it: ready, in grey for the last seconds, or not at all.
---@param slot AddonSlot
local function ShowSlot(slot)
    local group = groups[slot.place.group]
    local left = Example() and 0 or group.ends - GetTime()
    local cooling = left > 0
    slot.frame:SetShown(#slot.bands > 0 and (not cooling or left <= Addon.db.profile.cooldown + MARGIN))
    if not slot.frame:IsShown() then return end
    for index = 1, #slot.bands do
        local layer = slot.layers[index]
        layer.icon:SetDesaturated(cooling)
        layer.cooldown:SetCooldown(cooling and group.start or 0, cooling and group.length or 0)
    end
    if not Example() then ShowNeed(slot) end
end

---Whether you still have something of a group in a place that shows.
---@param key string
---@return boolean
local function Carries(key)
    for _, place in ipairs(Addon.PLACES) do
        if place.group == key and #Addon.slots[place.key].bands > 0 then return true end
    end
    return false
end

---Brings the places of a group in line with its cooldown, and sounds when that is over.
---@param key string
local function ShowGroup(key)
    local group = groups[key]
    for _, place in ipairs(Addon.PLACES) do
        if place.group == key then ShowSlot(Addon.slots[place.key]) end
    end
    local cooling = group.ends > GetTime()
    if group.waiting and not cooling and Carries(key) and (fighting or not Addon.db.profile.soundCombat) then
        Addon:PlayReady()
    end
    group.waiting = cooling
end

---Reads a group's cooldown; when it is new, sets the moments at which something changes.
---@param key string
local function ReadCooldown(key)
    local group = groups[key]
    if not group.item then return end
    local start, length, enable = C_Container.GetItemCooldown(group.item)
    if issecretvalue(start) or issecretvalue(length) or issecretvalue(enable) then return end
    local ends = length > SHORTEST and start + length or 0
    -- One that waits for the end of the fight: the game says when it starts.
    if enable == 0 then ends = math.huge end
    if ends == group.ends then return end
    group.start, group.length, group.ends = start, length, ends
    local left = ends - GetTime()
    if left > 0 and ends < math.huge then
        local function Show()
            ShowGroup(key)
        end
        C_Timer.After(left + MARGIN, Show)
        local grey = left - Addon.db.profile.cooldown
        if grey > 0 then C_Timer.After(grey, Show) end
    end
    ShowGroup(key)
end

---What the example shows in a place: what you carry, or the first of its kind.
---@param slot AddonSlot
local function FillExample(slot)
    if #slot.bands > 0 or not Addon.db.profile.slots[slot.place.key] then return end
    for _, item in ipairs(Addon.ITEMS) do
        if item.group == slot.place.group and item[slot.place.gives] then
            slot.bands[1] = { item = item, amount = 0, count = EXAMPLE_COUNT, from = 0, to = 1 }
            return
        end
    end
end

---Dresses a place's icons in the settings and what goes in them.
---@param slot AddonSlot
local function LayoutSlot(slot)
    local profile = Addon.db.profile
    Addon:FillBands(slot.place, slot.bands)
    if Example() then FillExample(slot) end
    for index, band in ipairs(slot.bands) do
        local layer = slot.layers[index] or MakeLayer(slot)
        slot.layers[index] = layer
        layer.icon:SetTexture(C_Item.GetItemIconByID(band.item.id))
        -- The font first: a text without one refuses SetText.
        Addon:SetFont(layer.count, profile.fontSize)
        layer.count:SetText(tostring(band.count))
        layer.count:SetShown(profile.count)
        SetBand(layer.need, band.from, band.to)
        local price = Addon:PayableFrom(band.item)
        layer.costs = price ~= nil
        if price then SetBand(layer.price, price, 1) end
        -- Without a price, or for the example, there is nothing to ask the game.
        layer.gate:SetAlpha(1)
        layer.face:SetAlpha(Example() and index == 1 and 1 or 0)
        layer.gate:Show()
    end
    for index = #slot.bands + 1, #slot.layers do
        slot.layers[index].gate:Hide()
    end
    if slot.bands[1] then groups[slot.place.group].item = slot.bands[1].item.id end
end

---Shows the icons as the settings and your state ask.
local function ShowFrame()
    local shown = Addon.db.profile.show == "always" or fighting
    Addon.frame:SetShown(Example() or shown and not UnitIsDeadOrGhost("player"))
    -- At once: a new layout made everything unseen.
    ShowNeeds()
end

---Brings everything in line with the bags and the settings.
function Addon:Layout()
    layoutWaits = false
    local profile = self.db.profile
    local step, taken = profile.size + profile.gap, 0
    for _, place in ipairs(self.PLACES) do
        local slot = self.slots[place.key]
        LayoutSlot(slot)
        slot.frame:SetSize(profile.size, profile.size)
        slot.frame:ClearAllPoints()
        if profile.column then
            slot.frame:SetPoint("TOP", self.frame, "TOP", 0, -taken * step)
        else
            slot.frame:SetPoint("LEFT", self.frame, "LEFT", taken * step, 0)
        end
        if #slot.bands > 0 then taken = taken + 1 end
    end
    local length = math.max(taken, 1) * step - profile.gap
    self.frame:SetSize(profile.column and profile.size or length, profile.column and length or profile.size)
    for key in pairs(groups) do
        ReadCooldown(key)
        ShowGroup(key)
    end
    ShowFrame()
end

---A new layout a little later, once for all changes until then.
function Addon:QueueLayout()
    if layoutWaits then return end
    layoutWaits = true
    C_Timer.After(LAYOUT_DELAY, function()
        self:Layout()
    end)
end

---@param key string a field of the profile
---@param value boolean|number|string
function Addon:Set(key, value)
    self.db.profile[key] = value
    -- Another moment to come back at: the cooldowns are read anew.
    if key == "cooldown" then
        groups.potion.ends, groups.stone.ends = 0, 0
    end
    self:QueueLayout()
end

---@param kind string one of KINDS
---@param on boolean
function Addon:SetKind(kind, on)
    self.db.profile.kinds[kind] = on
    self:QueueLayout()
end

---@param key string a place's
---@param on boolean
function Addon:SetSlot(key, on)
    self.db.profile.slots[key] = on
    self:QueueLayout()
end

---Shows the example, or no longer. Not in combat, where you need the real thing.
function Addon:ToggleTest()
    if fighting then return end
    testing = not testing
    self:Layout()
end

---@param on boolean you are moving frames
function Addon:SetEditing(on)
    editing = on
    self:Layout()
end

---@param _ Frame
---@param event string
local function OnVitals(_, event)
    if event == "UNIT_MAXHEALTH" or event == "UNIT_MAXPOWER" then
        Addon:QueueLayout()
    else
        QueueNeed()
    end
end

---Makes the frames, once, and listens.
function Addon:OnEnable()
    self.frame = CreateFrame("Frame", self.Global("Frame"), UIParent)
    self.frame:SetFrameStrata("LOW")
    for _, place in ipairs(self.PLACES) do
        self.slots[place.key] =
            { place = place, frame = CreateFrame("Frame", nil, self.frame), layers = {}, bands = {} }
    end
    fighting = InCombatLockdown()
    -- Only yours: AceEvent would hand over everybody's.
    local vitals = CreateFrame("Frame")
    vitals:SetScript("OnEvent", OnVitals)
    for _, event in ipairs({ "UNIT_HEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXHEALTH", "UNIT_MAXPOWER" }) do
        vitals:RegisterUnitEvent(event, "player")
    end
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD" }) do
        self:RegisterEvent(event, "QueueLayout")
    end
    self:RegisterEvent("BAG_UPDATE_COOLDOWN", function()
        for key in pairs(groups) do
            ReadCooldown(key)
        end
    end)
    for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
        self:RegisterEvent(event, ShowFrame)
    end
    self:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        fighting = true
        if Example() then
            testing, editing = false, false
            self:Layout()
        end
        ShowFrame()
    end)
    self:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        fighting = false
        ShowFrame()
    end)
    self:SetupPlace()
    self:Layout()
    for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self, event, "QueueLayout")
    end
end
