local _, ns = ...

-- Made by tools\items.mjs from the game's tables: do not edit.
-- What gives health or mana when used, from least to most of each; a share is of your maximum, cost is the health
-- it can take. What is in one group shares one cooldown.

---@type Addon
local Addon = ns

-- stylua: ignore
---@type AddonItem[]
Addon.ITEMS = {
    { id = 118, kind = "potion", group = "potion", level = 1, health = { 88, 113 } }, -- Minor Healing Potion
    { id = 858, kind = "potion", group = "potion", level = 3, health = { 175, 225 } }, -- Lesser Healing Potion
    { id = 929, kind = "potion", group = "potion", level = 12, health = { 350, 450 } }, -- Healing Potion
    { id = 1710, kind = "potion", group = "potion", level = 21, health = { 569, 731 } }, -- Greater Healing Potion
    { id = 2455, kind = "potion", group = "potion", level = 5, mana = { 140, 180 } }, -- Minor Mana Potion
    { id = 2456, kind = "potion", group = "potion", level = 5, health = { 113, 188 }, mana = { 90, 150 } }, -- Minor Rejuvenation Potion
    { id = 3385, kind = "potion", group = "potion", level = 14, mana = { 280, 360 } }, -- Lesser Mana Potion
    { id = 3827, kind = "potion", group = "potion", level = 22, mana = { 455, 585 } }, -- Mana Potion
    { id = 3928, kind = "potion", group = "potion", level = 35, health = { 875, 1125 } }, -- Superior Healing Potion
    { id = 6149, kind = "potion", group = "potion", level = 31, mana = { 700, 900 } }, -- Greater Mana Potion
    { id = 13443, kind = "potion", group = "potion", level = 41, mana = { 900, 1500 } }, -- Superior Mana Potion
    { id = 13444, kind = "potion", group = "potion", level = 49, mana = { 1350, 2250 } }, -- Major Mana Potion
    { id = 13446, kind = "potion", group = "potion", level = 45, health = { 1313, 2188 } }, -- Major Healing Potion
    { id = 18253, kind = "potion", group = "potion", level = 50, health = { 1800, 2200 }, mana = { 1440, 1760 } }, -- Major Rejuvenation Potion
    { id = 18839, kind = "potion", group = "potion", level = 35, health = { 875, 1125 } }, -- Combat Healing Potion
    { id = 18841, kind = "potion", group = "potion", level = 41, mana = { 900, 1500 } }, -- Combat Mana Potion
    { id = 223913, kind = "potion", group = "potion", level = 40, health = { 1350, 1650 } }, -- Major Healing Potion
    { id = 223914, kind = "potion", group = "potion", level = 20, health = { 585, 715 } }, -- Greater Healing Potion
    { id = 268881, kind = "potion", group = "potion", level = 1, health = { 88, 113 } }, -- Perishable Minor Healing Potion
    { id = 268882, kind = "potion", group = "potion", level = 3, health = { 175, 225 } }, -- Perishable Lesser Healing Potion
    { id = 268883, kind = "potion", group = "potion", level = 12, health = { 350, 450 } }, -- Perishable Healing Potion
    { id = 282011, kind = "potion", group = "potion", level = 1, healthShare = 0.3 }, -- Restored Healing Potion
    { id = 282013, kind = "potion", group = "potion", level = 1, manaShare = 0.2 }, -- Restored Mana Potion
    { id = 287966, kind = "potion", group = "potion", level = 1, health = { 88, 113 } }, -- Minor Healing Potion
    { id = 287967, kind = "potion", group = "potion", level = 1, health = { 175, 225 } }, -- Lesser Healing Potion
    { id = 287968, kind = "potion", group = "potion", level = 1, mana = { 140, 180 } }, -- Minor Mana Potion
    { id = 287969, kind = "potion", group = "potion", level = 1, mana = { 280, 360 } }, -- Lesser Mana Potion
    { id = 287977, kind = "potion", group = "potion", level = 1, health = { 569, 731 } }, -- Greater Healing Potion
    { id = 288896, kind = "potion", group = "potion", level = 1, health = { 875, 1125 } }, -- Superior Healing Potion
    { id = 288897, kind = "potion", group = "potion", level = 1, mana = { 900, 1500 } }, -- Superior Mana Potion
    { id = 17348, kind = "draught", group = "potion", level = 45, health = { 1225, 1575 } }, -- Major Healing Draught
    { id = 17349, kind = "draught", group = "potion", level = 35, health = { 700, 900 } }, -- Superior Healing Draught
    { id = 17351, kind = "draught", group = "potion", level = 45, mana = { 980, 1260 } }, -- Major Mana Draught
    { id = 17352, kind = "draught", group = "potion", level = 35, mana = { 560, 720 } }, -- Superior Mana Draught
    { id = 4596, kind = "discolored", group = "potion", level = 5, health = { 188, 213 } }, -- Minor Discolored Healing Potion
    { id = 241650, kind = "discolored", group = "potion", level = 60, health = { 3281, 3719 } }, -- Major Discolored Healing Potion
    { id = 247239, kind = "discolored", group = "potion", level = 3, health = { 375, 425 } }, -- Lesser Discolored Healing Potion
    { id = 247240, kind = "discolored", group = "potion", level = 12, health = { 750, 850 } }, -- Discolored Healing Potion
    { id = 247241, kind = "discolored", group = "potion", level = 21, health = { 1219, 1381 } }, -- Greater Discolored Healing Potion
    { id = 247242, kind = "discolored", group = "potion", level = 35, health = { 1875, 2125 } }, -- Superior Discolored Healing Potion
    { id = 12190, kind = "sleep", group = "potion", level = 35, health = { 1500, 1500 }, mana = { 1200, 1200 } }, -- Dreamless Sleep Potion
    { id = 20002, kind = "sleep", group = "potion", level = 55, health = { 2624, 2624 }, mana = { 2100, 2100 } }, -- Greater Dreamless Sleep Potion
    { id = 9144, kind = "wildvine", group = "potion", level = 35, health = { 1, 1875 }, mana = { 1, 1875 } }, -- Wildvine Potion
    { id = 5509, kind = "healthstone", group = "stone", level = 24, health = { 750, 750 } }, -- Healthstone
    { id = 5510, kind = "healthstone", group = "stone", level = 36, health = { 1200, 1200 } }, -- Greater Healthstone
    { id = 5511, kind = "healthstone", group = "stone", level = 12, health = { 375, 375 } }, -- Lesser Healthstone
    { id = 5512, kind = "healthstone", group = "stone", level = 1, health = { 150, 150 } }, -- Minor Healthstone
    { id = 9421, kind = "healthstone", group = "stone", level = 48, health = { 1800, 1800 } }, -- Major Healthstone
    { id = 19004, kind = "healthstone", group = "stone", level = 1, health = { 138, 138 } }, -- Minor Healthstone
    { id = 19005, kind = "healthstone", group = "stone", level = 1, health = { 150, 150 } }, -- Minor Healthstone
    { id = 19006, kind = "healthstone", group = "stone", level = 12, health = { 344, 344 } }, -- Lesser Healthstone
    { id = 19007, kind = "healthstone", group = "stone", level = 12, health = { 375, 375 } }, -- Lesser Healthstone
    { id = 19008, kind = "healthstone", group = "stone", level = 24, health = { 688, 688 } }, -- Healthstone
    { id = 19009, kind = "healthstone", group = "stone", level = 24, health = { 750, 750 } }, -- Healthstone
    { id = 19010, kind = "healthstone", group = "stone", level = 36, health = { 1100, 1100 } }, -- Greater Healthstone
    { id = 19011, kind = "healthstone", group = "stone", level = 36, health = { 1200, 1200 } }, -- Greater Healthstone
    { id = 19012, kind = "healthstone", group = "stone", level = 48, health = { 1650, 1650 } }, -- Major Healthstone
    { id = 19013, kind = "healthstone", group = "stone", level = 48, health = { 1800, 1800 } }, -- Major Healthstone
    { id = 5513, kind = "gem", group = "stone", level = 38, mana = { 550, 650 } }, -- Mana Jade
    { id = 5514, kind = "gem", group = "stone", level = 23, mana = { 375, 425 } }, -- Mana Agate
    { id = 8007, kind = "gem", group = "stone", level = 48, mana = { 775, 925 } }, -- Mana Citrine
    { id = 8008, kind = "gem", group = "stone", level = 58, mana = { 1000, 1200 } }, -- Mana Ruby
    { id = 12662, kind = "rune", group = "stone", level = 0, mana = { 900, 1500 }, cost = 1000 }, -- Demonic Rune
    { id = 20520, kind = "rune", group = "stone", level = 0, mana = { 900, 1500 }, cost = 1000 }, -- Dark Rune
    { id = 11562, kind = "root", group = "stone", level = 0, health = { 840, 840 } }, -- Crystal Restore
    { id = 11951, kind = "root", group = "stone", level = 45, health = { 875, 1125 } }, -- Whipper Root Tuber
    { id = 11952, kind = "root", group = "stone", level = 45, health = { 492, 570 }, mana = { 394, 456 } }, -- Night Dragon's Breath
    { id = 17747, kind = "root", group = "stone", level = 40, health = { 750, 750 }, mana = { 600, 600 } }, -- Razorlash Root
}
