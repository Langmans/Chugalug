local addonName, ns = ...

-- The addon object and its saved data. The addon object is the namespace the client hands every
-- file (`Addon`), and other addons reach it through AceAddon. Every name the game and other addons
-- see is made from the folder's name, NAME (README > Renaming).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceConsole-3.0", "AceEvent-3.0")
Addon.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "chug"

-- Classic Era; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

-- The saved data: the settings per profile, what is the same for every character in global.
-- slots: the PLACES that are on; kinds: the KINDS that count; when: "whole", "average" or "percent"; pick: "fit" or
-- "strongest"; low, margin and the percentages: shares of your health or mana; cooldown: for how many seconds
-- before its end it shows; font: nil for ElvUI's or the usual one; mover: a LibPutItThere way, nil for the best
-- there is; places: its spot -> where the icons stand.
---@type { profile: AddonProfile, global: AddonGlobal }
Addon.DEFAULTS = {
    profile = {
        slots = { health = true, healthstone = true, mana = true, manastone = true },
        kinds = {
            potion = true,
            draught = true,
            discolored = false,
            sleep = false,
            wildvine = false,
            healthstone = true,
            gem = true,
            rune = true,
            root = true,
        },
        when = "whole",
        healthPercent = 40,
        manaPercent = 40,
        pick = "fit",
        low = 20,
        margin = 30,
        show = "always",
        cooldown = 5,
        sound = Addon.NAME .. " Cork",
        soundCombat = true,
        size = 36,
        gap = 4,
        column = false,
        count = true,
        fontSize = 12,
        outline = "thin",
        places = {},
    },
    global = {},
}

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), Addon.DEFAULTS, true) --[[@as AddonDB]]
    self:SetupCommands()
    self:SetupOptions()
end
