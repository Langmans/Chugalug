local _, ns = ...

-- Where the icons stand, and what you move it with: ElvUI, EllesmereUI, BlizzMove or the game's Edit Mode.

---@type Addon
local Addon = ns
local L = Addon.L
---@type LibEditMode
local LEM = LibStub("LibEditMode")

-- Between the character and the rings another addon of ours, Lightsworn's Combat Tracker, has below it.
local DEFAULT = { point = "CENTER", x = 0, y = -115 }

-- The sliders, there and in the options: the profile's field, its text, and from where to where.
---@type table<string, AddonSlider>
Addon.SLIDERS = {
    size = { name = L.SIZE, min = 16, max = 80, step = 1 },
    gap = { name = L.GAP, min = 0, max = 40, step = 1 },
    fontSize = { name = L.FONT_SIZE, min = 8, max = 24, step = 1 },
}

---@param key string
---@return LibEditModeSetting
local function Setting(key)
    local slider = Addon.SLIDERS[key]
    return {
        kind = LEM.SettingType.Slider,
        name = slider.name,
        default = Addon.DEFAULTS.profile[key] --[[@as number]],
        minValue = slider.min,
        maxValue = slider.max,
        valueStep = slider.step,
        get = function()
            return Addon.db.profile[key] --[[@as number]]
        end,
        ---@param _ string the layout
        ---@param value number
        set = function(_, value)
            Addon:Set(key, value)
        end,
    }
end

function Addon:SetupPlace()
    self.place = LibStub("LibPutItThere-1.0"):New({
        frame = self.frame,
        key = self.Global("Mover"),
        addon = self.NAME,
        title = self.NAME,
        default = DEFAULT,
        way = self.db.profile.mover,
        ---@param spot string
        ---@return LibPutItThereSpot?
        get = function(spot)
            return self.db.profile.places[spot]
        end,
        ---@param spot string
        ---@param where LibPutItThereSpot?
        set = function(spot, where)
            self.db.profile.places[spot] = where
        end,
        settings = {
            Setting("size"),
            Setting("gap"),
            Setting("fontSize"),
        },
        ---@param on boolean
        onEdit = function(on)
            self:SetEditing(on)
        end,
    })
    self.place:Use(nil, DEFAULT)
end
