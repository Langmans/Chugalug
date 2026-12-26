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

function Tests:CallsExist()
    Exists(C_Timer.After)
    Exists(C_AddOns.GetAddOnMetadata)
    Exists(Settings.RegisterAddOnCategory)
    Exists(Screenshot)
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
    for _, item in ipairs(Addon.ITEMS) do
        Exists(C_Item.GetItemIconByID(item.id))
        local start, length, enable = C_Container.GetItemCooldown(item.id)
        Exists(start and length and enable)
    end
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
