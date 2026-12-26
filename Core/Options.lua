local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles.

---@type Addon
local Addon = ns
local L = Addon.L
---@type LibSharedMedia-3.0
local LSM = LibStub("LibSharedMedia-3.0")

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 520
local MIN_WIDTH, MIN_HEIGHT = 460, 400
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---An option kept in the profile under its own name.
---@param option table
---@return table option
local function Setting(option)
    ---@param info table AceConfig's
    ---@return boolean|number|string
    option.get = function(info)
        return Addon.db.profile[info[#info]] --[[@as boolean|number|string]]
    end
    ---@param info table AceConfig's
    ---@param value boolean|number|string
    option.set = function(info, value)
        Addon:Set(info[#info], value)
    end
    return option
end

---What other addons share of a kind, by name.
---@param kind string LibSharedMedia's
---@return table<string, string>
local function Media(kind)
    ---@type table<string, string>
    local values = {}
    for _, medium in ipairs(LSM:List(kind)) do
        values[medium] = medium
    end
    return values
end

---@param key string
---@param order number
---@return table option
local function SliderOption(key, order)
    local slider = Addon.SLIDERS[key]
    return Setting({
        type = "range",
        name = slider.name,
        order = order,
        min = slider.min,
        max = slider.max,
        step = slider.step,
    })
end

---A percentage that only matters while you go by your own, or only while you do not.
---@param name string
---@param desc string
---@param order number
---@param own boolean
---@return table option
local function Percentage(name, desc, order, own)
    return Setting({
        type = "range",
        name = name,
        desc = desc,
        order = order,
        min = 0,
        max = 100,
        step = 5,
        ---@return boolean
        hidden = function()
            return own ~= (Addon.db.profile.when == "percent")
        end,
    })
end

---@param name string
---@param order number
---@param args table<string, table>
---@return table option
local function Box(name, order, args)
    return { type = "group", inline = true, name = name, order = order, args = args }
end

---Boxes to tick, kept in a table of the profile.
---@param field "slots"|"kinds"
---@param name string
---@param desc string
---@param order number
---@param keys string[]
---@param Save fun(self: Addon, key: string, on: boolean)
---@return table option
local function Ticks(field, name, desc, order, keys, Save)
    ---@type table<string, string>
    local values = {}
    for _, key in ipairs(keys) do
        values[key] = L[field:upper() .. "_" .. key:upper()]
    end
    return {
        type = "multiselect",
        name = name,
        desc = desc,
        order = order,
        values = values,
        ---@param _ table AceConfig's info
        ---@param key string
        ---@return boolean
        get = function(_, key)
            return Addon.db.profile[field][key]
        end,
        ---@param _ table AceConfig's info
        ---@param key string
        ---@param on boolean
        set = function(_, key, on)
            Save(Addon, key, on)
        end,
    }
end

---The general page's own entries.
---@return table<string, table>
local function IconOptions()
    ---@type string[]
    local places = {}
    for index, place in ipairs(Addon.PLACES) do
        places[index] = place.key
    end
    local sound = Setting({
        type = "select",
        name = L.SOUND,
        desc = L.SOUND_DESC,
        order = 1,
        width = "double",
        dialogControl = "TakeYourPick-Sound",
        values = function()
            return Media("sound")
        end,
    })
    local Save = sound.set --[[@as fun(info: table, name: string)]]
    ---@param info table AceConfig's
    ---@param name string
    sound.set = function(info, name)
        Save(info, name)
        Addon:PlayReady()
    end
    return {
        desc = { type = "description", name = C_AddOns.GetAddOnMetadata(Addon.NAME, "Notes"), order = 1 },
        test = {
            type = "execute",
            name = L.TEST,
            desc = L.TEST_DESC,
            order = 2,
            func = function()
                Addon:ToggleTest()
            end,
        },
        move = {
            type = "execute",
            name = L.MOVE,
            desc = L.MOVE_DESC,
            order = 2.1,
            ---@return boolean
            hidden = function()
                return not Addon.place:CanToggle()
            end,
            func = function()
                Addon.place:Toggle()
            end,
        },
        mover = {
            type = "select",
            name = L.MOVER,
            desc = L.MOVER_DESC,
            order = 2.2,
            confirm = true,
            confirmText = L.MOVER_CONFIRM,
            ---@return table<string, string>
            values = function()
                local lib = LibStub("LibPutItThere-1.0") --[[@as LibPutItThere]]
                ---@type table<string, string>
                local values = {}
                for _, way in ipairs(lib:GetWays()) do
                    values[way] = lib.names[way]
                end
                return values
            end,
            ---@return boolean
            hidden = function()
                return #LibStub("LibPutItThere-1.0"):GetWays() < 2
            end,
            ---@return string?
            get = function()
                return Addon.place.way
            end,
            ---@param _ table AceConfig's info
            ---@param way LibPutItThereWay
            set = function(_, way)
                Addon:Set("mover", way)
                C_UI.Reload()
            end,
        },
        slots = Ticks("slots", L.SLOTS, L.SLOTS_DESC, 3, places, Addon.SetSlot),
        need = Box(L.NEED, 4, {
            when = Setting({
                type = "select",
                name = L.WHEN,
                desc = L.WHEN_DESC,
                order = 1,
                width = "double",
                values = { whole = L.WHEN_WHOLE, average = L.WHEN_AVERAGE, percent = L.WHEN_PERCENT },
                sorting = { "whole", "average", "percent" },
            }),
            healthPercent = Percentage(L.HEALTH_PERCENT, L.PERCENT_DESC, 2, true),
            manaPercent = Percentage(L.MANA_PERCENT, L.PERCENT_DESC, 3, true),
            pick = Setting({
                type = "select",
                name = L.PICK,
                order = 4,
                width = "double",
                values = { fit = L.PICK_FIT, strongest = L.PICK_STRONGEST },
                sorting = { "fit", "strongest" },
                ---@return boolean
                hidden = function()
                    return Addon.db.profile.when == "percent"
                end,
            }),
            low = Percentage(L.LOW, L.LOW_DESC, 5, false),
            margin = Setting({
                type = "range",
                name = L.MARGIN,
                desc = L.MARGIN_DESC,
                order = 6,
                min = 0,
                max = 90,
                step = 5,
            }),
            show = Setting({
                type = "select",
                name = L.SHOW,
                order = 7,
                values = { always = L.SHOW_ALWAYS, combat = L.SHOW_COMBAT },
                sorting = { "always", "combat" },
            }),
            cooldown = Setting({
                type = "range",
                name = L.COOLDOWN,
                desc = L.COOLDOWN_DESC,
                order = 8,
                min = 0,
                max = 120,
                step = 1,
            }),
        }),
        kinds = Ticks("kinds", L.KINDS, L.KINDS_DESC, 5, Addon.KINDS, Addon.SetKind),
        sound = Box(L.SOUND, 6, {
            sound = sound,
            soundCombat = Setting({ type = "toggle", name = L.SOUND_COMBAT, order = 2 }),
        }),
        icons = Box(L.ICONS, 7, {
            size = SliderOption("size", 1),
            gap = SliderOption("gap", 2),
            column = Setting({ type = "toggle", name = L.COLUMN, order = 3 }),
        }),
        text = Box(L.TEXT, 8, {
            count = Setting({ type = "toggle", name = L.COUNT, order = 1 }),
            font = {
                type = "select",
                name = L.FONT,
                desc = L.FONT_DESC,
                order = 2,
                dialogControl = "TakeYourPick-Font",
                values = function()
                    return Media("font")
                end,
                ---@return string?
                get = function()
                    return Addon.db.profile.font or LSM:GetDefault("font")
                end,
                ---@param _ table AceConfig's info
                ---@param font string
                set = function(_, font)
                    Addon:Set("font", font)
                end,
            },
            fontSize = SliderOption("fontSize", 3),
            outline = Setting({
                type = "select",
                name = L.OUTLINE,
                order = 4,
                values = { none = L.OUTLINE_NONE, thin = L.OUTLINE_THIN, thick = L.OUTLINE_THICK },
                sorting = { "none", "thin", "thick" },
            }),
        }),
    }
end

---@return table
function Addon:GetOptionsTable()
    local general = IconOptions()
    -- Only in a copy straight from the repository (Core\Dev.lua).
    general.dev = Addon.DevOptions and Addon:DevOptions() or nil
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = {
            general = {
                type = "group",
                name = L.GENERAL,
                order = 1,
                args = general,
            },
            profiles = ProfileOptions(),
        },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, function()
        return self:GetOptionsTable()
    end)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    -- Every other tab becomes a page under it, in the window's order.
    ---@type table<string, { name: string, order: number }>
    local tabs = self:GetOptionsTable().args
    ---@type string[]
    local keys = {}
    for key in pairs(tabs) do
        if key ~= "general" then keys[#keys + 1] = key end
    end
    ---@param a string
    ---@param b string
    table.sort(keys, function(a, b)
        return tabs[a].order < tabs[b].order
    end)
    for _, key in ipairs(keys) do
        dialog:AddToBlizOptions(addonName, tabs[key].name, addonName, key)
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end
