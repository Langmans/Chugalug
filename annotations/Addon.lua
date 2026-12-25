---@meta
-- The addon's own types, for the language server only: not in the .toc.

---@class Addon: AceAddon, AceConsole-3.0, AceEvent-3.0
---@field L table<string, string> the texts in the client's language
---@field NAME string the folder's name
---@field SLASH_ALIAS string the slash command's short name
---@field isEra boolean Classic Era rather than WoW: Forever
---@field db AddonDB
---@field DEFAULTS { profile: AddonProfile, global: AddonGlobal }
---@field ITEMS AddonItem[]
---@field PLACES AddonPlace[]
---@field KINDS string[]
---@field SLIDERS table<string, AddonSlider> by the profile's field
---@field OUTLINES table<string, string>
---@field Log fun(category: string, text: string, problem: string?)
---@field frame Frame what you move
---@field slots table<string, AddonSlot> by the place's key
---@field place LibPutItTherePlace
---@field DrawBox fun(frame: Frame)
---@field DevOptions? fun(self: Addon): table only in a copy straight from the repository

---@class AddonDB: AceDBObject-3.0
---@field profile AddonProfile
---@field global AddonGlobal

---@class AddonProfile
---@field mover? LibPutItThereWay
---@field slots table<string, boolean> a place's key -> it is on
---@field kinds table<string, boolean> a kind -> it counts
---@field when "whole"|"average"|"percent"
---@field healthPercent number
---@field manaPercent number
---@field pick "fit"|"strongest"
---@field low number
---@field margin number
---@field show "always"|"combat"
---@field cooldown number
---@field sound string
---@field soundCombat boolean
---@field size number
---@field gap number
---@field column boolean
---@field count boolean
---@field font? string
---@field fontSize number
---@field outline string
---@field places table<string, LibPutItThereSpot>

---@class AddonItem
---@field id number
---@field kind string one of KINDS
---@field group "potion"|"stone" what it shares its cooldown with
---@field level number
---@field health? number[] the least and the most
---@field mana? number[]
---@field healthShare? number of the most you can have
---@field manaShare? number
---@field cost? number the most health it takes

---@class AddonPlace
---@field key string
---@field gives "health"|"mana"
---@field group "potion"|"stone"

---An item that takes part in a place, and between which shares of your health or mana it shows.
---@class AddonBand
---@field item AddonItem
---@field amount number
---@field count number
---@field from number
---@field to number

---One icon of a place: the gate has the alpha of a rune's price, the face that of your need.
---@class AddonLayer
---@field gate Frame
---@field face Frame
---@field icon Texture
---@field cooldown Cooldown
---@field count FontString
---@field need LuaCurveObject
---@field price LuaCurveObject
---@field costs boolean

---@class AddonSlot
---@field place AddonPlace
---@field frame Frame
---@field layers AddonLayer[]
---@field bands AddonBand[]

---@class AddonGroup
---@field item? number what the cooldown is asked of
---@field start number
---@field length number
---@field ends number
---@field waiting boolean it was cooling when last looked at

---@class AddonSlider
---@field name string
---@field min number
---@field max number
---@field step number

---@class AddonElvMedia
---@field normFont string

---@class AddonElvEngine
---@field media AddonElvMedia

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type AddonElvEngine[]?
ElvUI = nil

---@class AddonElvFrame: Frame
---@field SetTemplate fun(self: AddonElvFrame, template: string)

---@class AddonGlobal
---@field dev? AddonDevData

---@class AddonDevData
---@field on boolean the dev screenshots are switched on
---@field shots table<string, string> when each kind was shot, which finds its screenshot

---@class AddonCommand
---@field args string what it takes, for the list
---@field help string what it does
---@field run fun(rest: string)
