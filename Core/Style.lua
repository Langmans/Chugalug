local _, ns = ...

-- The look: ElvUI's own box and font when it is there, else a plain dark box and LibSharedMedia's font. And the
-- sound: the addon's own, or one that other addons share.

---@type Addon
local Addon = ns
---@type LibSharedMedia-3.0
local LSM = LibStub("LibSharedMedia-3.0")

Addon.OUTLINES = { none = "", thin = "OUTLINE", thick = "THICKOUTLINE" }
-- Made by tools\sound.mjs.
LSM:Register("sound", Addon.NAME .. " Cork", ("Interface\\AddOns\\%s\\Sounds\\Cork.ogg"):format(Addon.NAME))

local SILENCE = "None" -- LibSharedMedia's own
local CHANNEL = "Master"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local PLAIN = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }

---ElvUI's shared fonts and colours; nil without it.
---@return AddonElvMedia?
local function ElvMedia()
    if type(ElvUI) == "table" then
        return (ElvUI --[[@as AddonElvEngine[] ]])[1].media
    end
end

---@param frame Frame
function Addon.DrawBox(frame)
    if ElvMedia() then
        (frame --[[@as AddonElvFrame]]):SetTemplate("Default")
        return
    end
    local box = frame --[[@as BackdropTemplate]]
    box:SetBackdrop(PLAIN)
    box:SetBackdropColor(0.08, 0.08, 0.08, 0.85)
    box:SetBackdropBorderColor(0, 0, 0, 1)
end

---@param text FontString
---@param size number
function Addon:SetFont(text, size)
    local elv, chosen = ElvMedia(), self.db.profile.font
    local file = elv and not chosen and elv.normFont or LSM:Fetch("font", chosen or LSM:GetDefault("font") or "") --[[@as string]]
    text:SetFont(file, size, self.OUTLINES[self.db.profile.outline])
end

---The sound for a cooldown that is over.
function Addon:PlayReady()
    local name = self.db.profile.sound
    local file = name ~= SILENCE and LSM:Fetch("sound", name, true)
    if file then
        PlaySoundFile(file --[[@as string]], CHANNEL)
    end
end
