-- A simulated WoW client, Forever or Classic Era: the API the addon and the Ace3 libraries touch, with
-- every value a test may want to vary exposed on the client object. NewClient() resets the globals
-- and loads the .toc's files (Ace3 included) into a fresh namespace, so tests never share state.
-- The load order and the .toc's metadata come from tests/helper.lua. Grow it with the addon: a new
-- call the addon makes gets its stand-in here, spec first.

-- What a hidden value looks like to the addon: only issecretvalue tells it apart.
SECRET = setmetatable({}, {
    __tostring = function()
        return "<secret>"
    end,
})

---A file's source as a release has it: the packager (BigWigsMods) comments out the lines
---between `--@debug@` and `--@end-debug@`, unless `dev` (a copy straight from the repository).
---The line count stays, so coverage still points at the right lines.
---@param file string
---@param dev boolean
---@return string
local function AsPackaged(file, dev)
    local handle = assert(io.open(file, "rb"))
    local source = handle:read("*a")
    handle:close()
    if dev or not source:find("--@debug@", 1, true) then return source end
    local lines, inDebug = {}, false
    for line in (source .. "\n"):gmatch("(.-)\r?\n") do
        if line:match("^%s*%-%-@end%-debug@") then
            inDebug = false
        elseif inDebug then
            line = "--" .. line
        elseif line:match("^%s*%-%-@debug@") then
            inDebug = true
        end
        lines[#lines + 1] = line
    end
    return table.concat(lines, "\n")
end

---Compiled once per run and kind of copy: a file's chunk runs again for every client, each time
---from the top.
---@type table<string, function>
local chunks = {}
---@param file string
---@param dev boolean
---@return function
local function Chunk(file, dev)
    local key = (dev and "dev:" or "release:") .. file
    chunks[key] = chunks[key] or assert(loadstring(AsPackaged(file, dev), "@" .. file))
    return chunks[key]
end

---Packs varargs with their count, nils included (Lua 5.1 has no table.pack).
local function pack(...)
    return { n = select("#", ...), ... }
end

-- WoW's Lua 5.1 passes xpcall's extra arguments on to the function, as Lua 5.2 does; plain 5.1
-- drops them. Ace3 relies on it (AceAddon calls OnInitialize as xpcall(func, handler, addon)).
local plainXpcall = xpcall
function xpcall(func, handler, ...)
    local args = pack(...)
    return plainXpcall(function()
        return func(unpack(args, 1, args.n))
    end, handler)
end

---@class TestClientOptions
---@field saved table? the saved variables as the saved file left them
---@field addonName string? the addon's folder name: every name it shows the game comes from it
---@field dev boolean? a copy straight from the repository: `--@debug@` blocks run
---@field era boolean? Classic Era instead of WoW: Forever; by default Forever when the addon has
---a Forever .toc
---@field locale string? the client's language, enUS by default
---@field elvui boolean? ElvUI is loaded
---@field addons table<string, string>? the other addons that are on, name -> title

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local addonName = opts.addonName or TOC_NAME
    local function noop() end
    local era = opts.era
    if era == nil then era = TOCS.forever == nil end
    local toc = era and TOCS.era or TOCS.forever
    local client = {
        time = 1000,
        frames = {},
        printed = {},
        errors = {},
        loggedIn = false,
        inCombat = false,
        screenshots = 0,
    }

    WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_CAMELOT = 1, 2, 18
    WOW_PROJECT_ID = era and WOW_PROJECT_CLASSIC or WOW_PROJECT_CAMELOT
    function GetLocale()
        return opts.locale or "enUS"
    end
    function GetTime()
        return client.time
    end
    date = os.date
    function Screenshot()
        client.screenshots = client.screenshots + 1
    end
    function IsLoggedIn()
        return client.loggedIn
    end
    -- An error the addon or a library reports without raising is kept for the test to check.
    function geterrorhandler()
        return function(err)
            client.errors[#client.errors + 1] = tostring(err)
        end
    end
    function securecallfunction(func, ...)
        return func(...)
    end
    function hooksecurefunc(target, name, hook)
        if type(target) ~= "table" then
            target, name, hook = _G, target, name
        end
        local original = target[name]
        target[name] = function(...)
            local results = pack(original(...))
            hook(...)
            return unpack(results, 1, results.n)
        end
    end
    function InCombatLockdown()
        return client.inCombat
    end
    C_EventUtils = {
        IsEventValid = function()
            return true
        end,
    }
    issecretvalue = not era
            and function(value)
                return value == SECRET or type(value) == "table" and value.hidden ~= nil
            end
        or nil

    -- The player, as AceDB names its sections.
    function UnitName()
        return "Aldo"
    end
    UnitNameUnmodified = UnitName
    function UnitClass()
        return "Paladin", "PALADIN"
    end
    function UnitRace()
        return "Human", "Human", 1
    end
    function UnitFactionGroup()
        return "Alliance", "Alliance"
    end
    function GetRealmName()
        return "Doomhowl"
    end
    GetNormalizedRealmName = GetRealmName
    function GetCurrentRegion()
        return 3
    end
    function GetCurrentRegionName()
        return "EU"
    end

    -- The client's bit library; plain Lua 5.1 has none.
    bit = {
        band = function(a, b)
            local result, place = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then result = result + place end
                a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
            end
            return result
        end,
    }

    -- WoW's string and table shorthands.
    strmatch, strfind, strsub, strlower, strupper, strlen, format, gsub =
        string.match, string.find, string.sub, string.lower, string.upper, string.len, string.format, string.gsub
    tinsert, tremove, tconcat = table.insert, table.remove, table.concat
    min, max, floor = math.min, math.max, math.floor
    -- Counts characters, not bytes; the names in the tests are ASCII, so bytes will do.
    strlenutf8 = string.len
    function strtrim(text, chars)
        chars = chars or " \t\r\n"
        local set = "[" .. chars:gsub("[%]%%%-%^]", "%%%0") .. "]"
        return (text:gsub("^" .. set .. "+", ""):gsub(set .. "+$", ""))
    end
    function strsplit(sep, text, limit)
        local parts, start = {}, 1
        while true do
            if limit and #parts == limit - 1 then break end
            local at = text:find(sep, start, true)
            if not at then break end
            parts[#parts + 1] = text:sub(start, at - 1)
            start = at + #sep
        end
        parts[#parts + 1] = text:sub(start)
        return unpack(parts)
    end
    string.split = strsplit
    function strjoin(sep, ...)
        return table.concat({ ... }, sep)
    end
    function wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    table.wipe = wipe
    function tostringall(...)
        local out = pack(...)
        for i = 1, out.n do
            out[i] = tostring(out[i])
        end
        return unpack(out, 1, out.n)
    end
    function CopyTable(source)
        local copy = {}
        for key, value in pairs(source) do
            copy[key] = type(value) == "table" and CopyTable(value) or value
        end
        return copy
    end

    -- Frames: a frame keeps its events, scripts, shown state, points, size, text and the like; any
    -- other capitalised method is a no-op.
    local Region = {}
    Region.__index = function(_, key)
        if Region[key] then return Region[key] end
        if type(key) == "string" and key:match("^%u") then return noop end
    end
    function Region:Show()
        if self.shown then return end
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    -- Hiding a shown frame runs its OnHide script and hooks, as on the client.
    function Region:Hide()
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
        for _, hook in ipairs(self.hooks.OnHide or {}) do
            hook(self)
        end
    end
    function Region:SetShown(shown)
        if shown then
            self:Show()
        else
            self:Hide()
        end
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function Region:SetResizeBounds(minWidth, minHeight)
        self.resizeBounds = { minWidth, minHeight }
    end
    function Region:RegisterEvent(event)
        assert(C_EventUtils.IsEventValid(event), "unknown event " .. event)
        self.events[event] = true
    end
    function Region:RegisterUnitEvent(event, unit)
        self.events[event] = unit
    end
    function Region:SetCooldown(start, duration)
        self.cooldown = { start, duration }
    end
    function Region:SetDesaturated(on)
        self.desaturated = on
    end
    function Region:UnregisterEvent(event)
        self.events[event] = nil
    end
    function Region:UnregisterAllEvents()
        self.events = {}
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:GetScript(script)
        return self.scripts[script]
    end
    function Region:HookScript(script, handler)
        self.hooks[script] = self.hooks[script] or {}
        table.insert(self.hooks[script], handler)
    end
    function Region:GetName()
        return self.name
    end
    function Region:GetParent()
        return self.parent
    end
    -- Sizes: what was set, else a plausible number, so layout code that does arithmetic on them
    -- (AceGUI's) runs.
    function Region:SetWidth(width)
        self:SetSize(width, self.height)
    end
    function Region:SetHeight(height)
        self:SetSize(self.width, height)
    end
    function Region:SetSize(width, height)
        self.width, self.height = width, height
        for _, hook in ipairs(self.hooks and self.hooks.OnSizeChanged or {}) do
            hook(self, width, height)
        end
    end
    function Region:GetWidth()
        return self.width or 100
    end
    function Region:GetHeight()
        return self.height or 20
    end
    function Region:GetSize()
        return self:GetWidth(), self:GetHeight()
    end
    function Region:GetStringWidth()
        return #(self.text or "") * 6
    end
    Region.GetTextWidth = Region.GetStringWidth
    for _, getter in ipairs({ "GetStringHeight", "GetFrameLevel", "GetLeft", "GetBottom", "GetRight", "GetTop" }) do
        Region[getter] = function()
            return 0
        end
    end
    function Region:GetEffectiveScale()
        return 1
    end
    function Region:GetScale()
        return 1
    end
    function Region:GetAttribute(name)
        return self.attributes and self.attributes[name]
    end
    function Region:SetAlpha(alpha)
        self.alpha = alpha
    end
    function Region:GetAlpha()
        return 1
    end
    function Region:SetPoint(point, relativeTo, relativePoint, x, y)
        self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    function Region:ClearAllPoints()
        self.points = {}
    end
    function Region:GetPoint(index)
        local p = self.points[index or 1]
        if p then return p[1], p[2], p[3], p[4], p[5] end
    end
    function Region:GetText()
        return self.text
    end
    function Region:SetText(text)
        if self.kind == "FontString" and not self.font then error("FontString:SetText(): Font not set", 2) end
        self.text = text
    end
    function Region:SetFont(path, size, flags)
        self.font = { path, size, flags }
        return true
    end
    local function newRegion(fields)
        fields = fields or {}
        fields.shown = true
        fields.events, fields.scripts, fields.hooks, fields.points = {}, {}, {}, {}
        return setmetatable(fields, Region)
    end
    function Region:CreateTexture()
        return newRegion({ parent = self, kind = "Texture" })
    end
    -- A template brings a font; without one the text needs SetFont before SetText.
    function Region:CreateFontString(_, _, template)
        return newRegion({ parent = self, kind = "FontString", font = template and { template } })
    end
    function Region:CreateAnimationGroup()
        return newRegion()
    end
    function Region:CreateAnimation()
        return newRegion()
    end
    -- A button's textures and label, made on first ask, as AceGUI's widgets style them.
    for _, getter in ipairs({
        "GetNormalTexture",
        "GetPushedTexture",
        "GetHighlightTexture",
        "GetDisabledTexture",
        "GetCheckedTexture",
        "GetFontString",
    }) do
        Region[getter] = function(self)
            local key = "_" .. getter
            if not rawget(self, key) then rawset(self, key, newRegion()) end
            return rawget(self, key)
        end
    end

    -- A status bar, and what else the tracker sets: kept as it was given.
    function Region:SetMinMaxValues(least, most)
        self.least, self.most = least, most
    end
    function Region:SetValue(value)
        self.value = value
    end
    function Region:SetStatusBarTexture(texture)
        self.barTexture = texture
    end
    function Region:SetStatusBarColor(...)
        self.barColor = { ... }
    end
    function Region:GetStatusBarTexture()
        self.fill = self.fill or newRegion({ parent = self, kind = "Texture" })
        return self.fill
    end
    function Region:SetTexture(texture)
        self.texture = texture
    end
    function Region:CreateMaskTexture()
        return newRegion({ parent = self, kind = "MaskTexture" })
    end
    function Region:AddMaskTexture(mask)
        assert(mask.kind == "MaskTexture")
    end
    function Region:SetAllPoints(to)
        self.points = { { "ALL", to or self.parent } }
    end
    function Region:SetClipsChildren(clips)
        self.clips = clips
    end
    if opts.elvui then
        function Region:SetTemplate(template, _, ignoreUpdates)
            self.elvTemplate, self.ignoreUpdates = template, ignoreUpdates
        end
    end
    -- ElvUI's engine: its look and its movers.
    ElvUI = nil
    -- One level deep: enough for a mover's holder, whose frames stay the same.
    local function CopyTable(from)
        local copy = {}
        for key, value in pairs(from) do
            copy[key] = value
        end
        return copy
    end
    if opts.elvui then
        ElvUI = {
            {
                media = { normTex = "elv-bar", normFont = "elv-font" },
                db = {},
                -- Its movers by name: each with its button, the frame it carries and where that began.
                CreatedMovers = {},
                DisabledMovers = {},
                CreateMover = function(E, parent, name, text)
                    assert(not E.CreatedMovers[name] and not E.DisabledMovers[name], "a mover twice")
                    local mover = CreateFrame("Button", name)
                    mover.text, mover.shown = text, false
                    E.CreatedMovers[name] = { mover = mover, parent = parent, originPoint = { parent:GetPoint(1) } }
                    E:SetMoverPoints(name, parent)
                end,
                SetMoverPoints = function(E, name, parent)
                    local holder = E.CreatedMovers[name]
                    holder.mover.points = { E.db.movers and E.db.movers[name] or holder.originPoint }
                    if parent then parent.points = { { "CENTER", holder.mover } } end
                end,
                DisableMover = function(E, name)
                    if E.DisabledMovers[name] then return end
                    local holder = assert(E.CreatedMovers[name], "no such mover")
                    E.DisabledMovers[name], E.CreatedMovers[name] = CopyTable(holder), nil
                    if E.configMode then holder.mover:Hide() end
                end,
                EnableMover = function(E, name)
                    if E.CreatedMovers[name] then return end
                    local holder = assert(E.DisabledMovers[name], "no such mover")
                    E.CreatedMovers[name], E.DisabledMovers[name] = CopyTable(holder), nil
                    if E.configMode then holder.mover:Show() end
                end,
                ToggleMovers = function(E, show, which)
                    E.configMode = show
                    for name, holder in pairs(E.CreatedMovers) do
                        holder.mover:SetShown(show and (which == "all" or which == name))
                    end
                end,
                -- With a mover's name: on, for that one. Without: on or off, for all.
                ToggleMoveMode = function(E, which)
                    E.ConfigurationMode = which ~= nil or not E.ConfigurationMode
                    E:ToggleMovers(E.ConfigurationMode, which or "all")
                end,
            },
        }
    end

    -- The player: client.level, client.health and client.mana as shares of client.maxHealth and client.maxMana.
    -- As in combat, an addon only gets them through a curve, as a number it can draw with but not look at;
    -- client.alpha says what a frame came out as.
    client.level, client.health, client.mana, client.maxHealth, client.maxMana = 60, 1, 1, 4000, 3000
    client.dead, client.instance = false, "none"
    local function hidden(value)
        return setmetatable({ hidden = value }, { __tostring = SECRET.__tostring })
    end
    C_CurveUtil = {
        CreateCurve = function()
            local curve = { points = {} }
            function curve:SetType(kind)
                self.kind = kind
            end
            function curve:ClearPoints()
                self.points = {}
            end
            function curve:AddPoint(x, y)
                local last = self.points[#self.points]
                assert(x >= 0 and x <= 1 and (not last or x > last[1]), "points go up, from 0 to 1")
                self.points[#self.points + 1] = { x, y }
            end
            return curve
        end,
    }
    local function evaluate(curve, share)
        assert(curve.kind == Enum.LuaCurveType.Step)
        local result = 0
        for _, point in ipairs(curve.points) do
            if share >= point[1] then result = point[2] end
        end
        return hidden(result)
    end
    -- client.asked: how often the health or mana was asked for.
    client.asked = 0
    function UnitHealthPercent(unit, predicted, curve)
        assert(unit == "player" and predicted == false)
        client.asked = client.asked + 1
        return evaluate(curve, client.health)
    end
    function UnitPowerPercent(unit, power, unmodified, curve)
        assert(unit == "player" and power == Enum.PowerType.Mana and unmodified == false)
        client.asked = client.asked + 1
        return evaluate(curve, client.mana)
    end
    ---How much of a frame shows, its parents' included.
    function client.alpha(frame)
        local alpha = 1
        while frame do
            if not frame.shown then return 0 end
            local own = frame.alpha or 1
            alpha, frame = alpha * (type(own) == "table" and own.hidden or own), frame.parent
        end
        return alpha
    end
    function UnitHealthMax()
        return client.maxHealth
    end
    function UnitPowerMax(_, power)
        assert(power == Enum.PowerType.Mana)
        return client.maxMana
    end
    function UnitLevel()
        return client.level
    end
    function UnitIsDeadOrGhost()
        return client.dead
    end
    function IsInInstance()
        return client.instance ~= "none", client.instance
    end
    -- client.bags: item -> how many. client.cooldowns: "potion" or "stone" -> { start, duration, enable }, by the
    -- group that shares it.
    client.bags, client.cooldowns = {}, {}
    C_Item = {
        GetItemCount = function(item)
            return client.bags[item] or 0
        end,
        GetItemIconByID = function(item)
            return "icon " .. item
        end,
        GetItemNameByID = function(item)
            return "Item " .. item
        end,
    }
    C_Container = {
        GetItemCooldown = function(id)
            for _, item in ipairs(client.Addon.ITEMS) do
                if item.id == id then return unpack(client.cooldowns[item.group] or { 0, 0, 1 }) end
            end
            error("no such item")
        end,
    }
    -- What was played, "file channel" each.
    client.played = {}
    function PlaySoundFile(file, channel)
        client.played[#client.played + 1] = file .. " " .. channel
    end
    ---Drinks or uses one: it is gone from the bags, and its group cools down.
    function client:drink(id, group, seconds)
        self.bags[id] = self.bags[id] - 1
        self.cooldowns[group] = { self.time, seconds or 120, 1 }
        return self:fire("BAG_UPDATE_COOLDOWN"):fire("BAG_UPDATE_DELAYED")
    end
    ---Health and mana as shares of the most, and the game saying so.
    function client:vitals(health, mana)
        self.health, self.mana = health, mana
        self:fire("UNIT_HEALTH", "player"):fire("UNIT_POWER_UPDATE", "player", "MANA")
        return self:advance(0.3)
    end
    ---The fight begins or ends.
    function client:combat(on)
        if not on then self.inCombat = false end
        self:fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        self.inCombat = on
        return self
    end
    C_UIFileAsset = {
        IsKnownFile = function()
            return true
        end,
    }
    Enum = { LuaCurveType = { Linear = 0, Step = 1 }, PowerType = { Mana = 0 } }

    function CreateFrame(kind, name, parent, template)
        local frame = newRegion({ kind = kind, name = name, parent = parent, template = template })
        client.frames[#client.frames + 1] = frame
        if name then _G[name] = frame end
        return frame
    end
    UIParent = newRegion({ name = "UIParent", width = 1920, height = 1080 })
    WorldFrame = newRegion()
    GameTooltip = newRegion({ name = "GameTooltip", shown = false })

    -- Global strings and constants the Ace3 GUI reads.
    FONT_COLOR_CODE_CLOSE, NORMAL_FONT_COLOR_CODE = "|r", "|cffffd200"
    NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
    STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    ACCEPT, CANCEL, CLOSE, OKAY, NOT_BOUND, YES, NO = "Accept", "Cancel", "Close", "Okay", "Not Bound", "Yes", "No"

    -- The settings window: every page added, by ID; client.pageNames in the order they came.
    client.categories, client.pageNames = {}, {}
    local nextID = 1
    local function newCategory(frame, name, parent)
        local category = { frame = frame, name = name, parent = parent, ID = nextID }
        nextID = nextID + 1
        function category:GetID()
            return self.ID
        end
        return category
    end
    Settings = {
        RegisterCanvasLayoutCategory = newCategory,
        RegisterCanvasLayoutSubcategory = function(parent, frame, name)
            local category = newCategory(frame, name, parent)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = name
            return category
        end,
        RegisterAddOnCategory = function(category)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = category.name
        end,
        GetCategory = function(id)
            return client.categories[id]
        end,
        OpenToCategory = noop,
    }

    -- client.timers: pending C_Timer callbacks; client:advance runs the ones that come due.
    client.timers = {}
    C_Timer = {
        After = function(seconds, callback)
            client.timers[#client.timers + 1] = { at = client.time + seconds, callback = callback }
        end,
        NewTicker = function(seconds, callback)
            local timer = { at = client.time + seconds, callback = callback, every = seconds }
            client.timers[#client.timers + 1] = timer
            function timer:Cancel()
                self.cancelled = true
            end
            return timer
        end,
    }

    -- client.printed: every chat line, whether through print or the default chat frame.
    DEFAULT_CHAT_FRAME = newRegion()
    function DEFAULT_CHAT_FRAME:AddMessage(text)
        client.printed[#client.printed + 1] = text
    end
    function print(...)
        client.printed[#client.printed + 1] = table.concat({ tostringall(...) }, " ")
    end

    C_AddOns = {
        GetAddOnMetadata = function(name, key)
            if name == addonName then return toc.metadata[key] end
            return key == "Title" and opts.addons and opts.addons[name] or nil
        end,
        IsAddOnLoaded = function(name)
            local loaded = opts.addons ~= nil and opts.addons[name] ~= nil
            return loaded, loaded
        end,
    }

    -- What the client was asked to reload.
    client.reloads = 0
    C_UI = {
        Reload = function()
            client.reloads = client.reloads + 1
        end,
    }

    SlashCmdList = {}
    hash_SlashCmdList = {}
    _G[addonName .. "DB"] = opts.saved
    UISpecialFrames = {}

    -- LibEditMode drives Blizzard's Edit Mode, which this client does not have; a stand-in with
    -- the same calls takes its place. client.editMode: the frames added, their default position,
    -- settings and move callback, and the layout callbacks. client:loadLayout, :enterEditMode,
    -- :exitEditMode and :moveInEditMode act as the game would.
    local editMode = {
        frames = {},
        layout = {},
        enter = {},
        exit = {},
        active = nil,
        SettingType = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10 },
    }
    client.editMode = editMode
    function editMode:AddFrame(frame, callback, default, name)
        self.frames[frame] = { callback = callback, default = default, name = name, settings = {} }
    end
    function editMode:AddFrameSettings(frame, settings)
        assert(self.frames[frame], "frame must be registered")
        self.frames[frame].settings = settings
    end
    function editMode:RegisterCallback(event, callback)
        table.insert(self[event], callback)
        if event == "layout" and self.active then callback(self.active) end
    end
    function editMode:GetActiveLayoutName()
        return self.active
    end
    ---The game loads an Edit Mode layout (at login, or the player picks another).
    function client:loadLayout(name)
        editMode.active = name
        for _, callback in ipairs(editMode.layout) do
            callback(name)
        end
        return self
    end
    function client:enterEditMode()
        for _, callback in ipairs(editMode.enter) do
            callback()
        end
        return self
    end
    function client:exitEditMode()
        for _, callback in ipairs(editMode.exit) do
            callback()
        end
        return self
    end
    ---The player drags a frame in Edit Mode; LibEditMode then anchors it to UIParent.
    function client:moveInEditMode(frame, point, x, y)
        frame:ClearAllPoints()
        frame:SetPoint(point, x, y)
        editMode.frames[frame].callback(frame, editMode.active, point, x, y)
        return self
    end
    ---A setting of a frame's Edit Mode dialog, by name.
    function client:editModeSetting(frame, name)
        for _, setting in ipairs(editMode.frames[frame].settings) do
            if setting.name == name then return setting end
        end
    end

    -- The libraries keep themselves in globals; a fresh client starts without any.
    LibStub = nil
    local ns = {}
    for _, file in ipairs(toc.files) do
        local path = file:gsub("^%./", "")
        if not path:match("^Libs/LibEditMode/") then Chunk(file, opts.dev == true)(addonName, ns) end
        if path:match("LibStub%.lua$") and not LibStub:GetLibrary("LibEditMode", true) then
            local lib = LibStub:NewLibrary("LibEditMode", 1)
            for key, value in pairs(editMode) do
                lib[key] = value
            end
            client.editMode, editMode = lib, lib
        end
    end
    -- client.Addon: the addon object, which is also the namespace the client hands its files.
    client.Addon = ns

    ---Delivers an event to every frame registered for it.
    function client:fire(event, ...)
        for _, frame in ipairs(self.frames) do
            local wanted = frame.events[event]
            if frame.scripts.OnEvent and (wanted == true or wanted and wanted == (...)) then
                frame.scripts.OnEvent(frame, event, ...)
            end
        end
        return self
    end

    ---Moves the clock on in steps of a tenth of a second: each step runs the timers that came due (a
    ---timer set by another one too) and draws a frame, so every shown frame's OnUpdate runs.
    function client:advance(seconds)
        local till = self.time + seconds
        while self.time < till - 0.001 do
            self.time = math.min(till, self.time + 0.1)
            local due = {}
            for i = #self.timers, 1, -1 do
                local timer = self.timers[i]
                if timer.cancelled then
                    table.remove(self.timers, i)
                elseif timer.at <= self.time + 0.001 then
                    table.insert(due, 1, timer)
                    if timer.every then
                        timer.at = timer.at + timer.every
                    else
                        table.remove(self.timers, i)
                    end
                end
            end
            for _, timer in ipairs(due) do
                timer.callback()
            end
            for _, frame in ipairs(self.frames) do
                local onUpdate = frame.scripts.OnUpdate
                if frame.shown and onUpdate then onUpdate(frame, 0.1) end
            end
        end
        return self
    end

    ---What the client does at login: ADDON_LOADED, PLAYER_LOGIN, then the loading screen ends.
    function client:login()
        self:fire("ADDON_LOADED", "SomeOtherAddon")
        self:fire("ADDON_LOADED", addonName)
        self.loggedIn = true
        self:fire("PLAYER_LOGIN")
        self:fire("PLAYER_ENTERING_WORLD", true, false)
        return self:advance(1)
    end

    function client:logout()
        return self:fire("PLAYER_LOGOUT")
    end

    ---Runs a line of the addon's slash command the way the chat box does; `command` picks another
    ---of its commands (the alias), the addon's own name by default.
    function client:slash(message, command)
        SlashCmdList["ACECONSOLE_" .. (command or addonName):upper()](message)
        return self:advance(0.5)
    end

    function client:printedContains(text)
        for _, line in ipairs(self.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end

    return client
end

function Saved()
    return _G[TOC_SAVED]
end
