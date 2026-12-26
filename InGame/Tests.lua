--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist and what they return. tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, Exists = Unit.AreEqual, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

-- A failed check ends its test, and Exists does not say of what. So names are looked up as a list, and
-- a test compares all that are missing with "" at once.

---Adds the globals the client does not have to the missing ones.
---@param missing string[]
---@param names string[] with dots for what is in a table: C_Timer.After
local function LookUp(missing, names)
    for _, name in ipairs(names) do
        local value = _G --[[@as WoWUnitValue]]
        for key in name:gmatch("[^.]+") do
            value = (type(value) == "table" and value[key] or nil) --[[@as WoWUnitValue]]
        end
        if not value then missing[#missing + 1] = name end
    end
end

function Tests:CallsExist()
    local missing = {}
    LookUp(missing, {
        "C_Timer.After",
        "C_AddOns.GetAddOnMetadata",
        "Settings.RegisterAddOnCategory",
        "Screenshot",
        "C_Container.GetItemCooldown",
        "C_CurveUtil.CreateCurve",
        "C_Item.GetItemCount",
        "C_Item.GetItemIconByID",
        "UnitHealthPercent",
        "UnitPowerPercent",
        "issecretvalue",
    })
    AreEqual("", table.concat(missing, ", "))
end

function Tests:CurvesAreEvaluated()
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, 1)
    -- Also when it is hidden, a frame takes it.
    local frame = CreateFrame("Frame")
    frame:SetAlpha(UnitHealthPercent("player", false, curve) --[[@as number]])
    frame:SetAlpha(UnitPowerPercent("player", Enum.PowerType.Mana, false, curve) --[[@as number]])
    curve:ClearPoints()
    Exists(true)
end

function Tests:ItemsAreKnown()
    local missing = {}
    for _, item in ipairs(Addon.ITEMS) do
        local start, length, enable = C_Container.GetItemCooldown(item.id)
        if not (C_Item.GetItemIconByID(item.id) and start and length and enable) then
            missing[#missing + 1] = tostring(item.id)
        end
    end
    AreEqual("", table.concat(missing, ", "))
end

function Tests:TextNeedsAFontFirst()
    local text = CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
    AreEqual(false, (pcall(text.SetText, text, "5")))
    Addon:SetFont(text, 12)
    AreEqual(true, (pcall(text.SetText, text, "5")))
end

function Tests:SavedDataIsLoaded()
    Exists(Addon.db)
    AreEqual(Addon.db.sv, _G[Addon.Global("DB")])
end
--@end-debug@
