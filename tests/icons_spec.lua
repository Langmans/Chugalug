-- What shows when (Core\Pick.lua, Core\Icons.lua): the strongest item you carry that fits in what is missing,
-- and how long it cools down.

local SUPERIOR_HEALING, MAJOR_HEALING, HEALING = 3928, 13446, 929 -- 1125, 2188 and 450 at most
local MANA, MAJOR_MANA = 3827, 13444 -- 585, 2250
local HEALTHSTONE, RUNE, RUBY = 9421, 20520, 8008 -- 1800; 1500 for 1000 health; 1200

local function start(bags, profile, opts)
    opts = opts or {}
    opts.saved = { profiles = { Default = profile or {} } }
    local client = NewClient(opts)
    client.bags = bags
    for key, value in pairs(opts.player or {}) do
        client[key] = value
    end
    return client:login(), client.Addon
end

---The items that show in a slot, "3928 grey" for one that cools down.
local function shown(client, key)
    local found = {}
    for _, layer in ipairs(client.Addon.slots[key].layers) do
        if client.alpha(layer.face) > 0 then
            found[#found + 1] = layer.icon.texture:match("%d+") .. (layer.icon.desaturated and " grey" or "")
        end
    end
    return table.concat(found, ", ")
end

describe("a potion", function()
    it("shows once the whole of it fits in what you miss, also in combat", function()
        local client = start({ [SUPERIOR_HEALING] = 5 }) -- 1125 of 4000: below 72%
        assert.are.equal("", shown(client, "health"))
        client:combat(true):vitals(0.73, 1)
        assert.are.equal("", shown(client, "health"))
        client:vitals(0.71, 1)
        assert.are.equal("3928", shown(client, "health"))
        client:vitals(1, 1)
        assert.are.equal("", shown(client, "health"))
        assert.are.same({}, client.errors)
    end)

    it("is the strongest that fits: one at a time, stronger ones as you miss more", function()
        local client = start({ [SUPERIOR_HEALING] = 5, [MAJOR_HEALING] = 1, [HEALING] = 2 })
        client:vitals(0.85, 1)
        assert.are.equal("929", shown(client, "health"))
        client:vitals(0.6, 1)
        assert.are.equal("3928", shown(client, "health"))
        client:vitals(0.4, 1)
        assert.are.equal("13446", shown(client, "health"))
    end)

    it("is one of two that give as much", function()
        local client = start({ [SUPERIOR_HEALING] = 5, [18839] = 1 })
        client:vitals(0.6, 1)
        assert.are.equal("3928", shown(client, "health"))
    end)

    it("can always be your strongest", function()
        local client = start({ [MAJOR_HEALING] = 1, [HEALING] = 2 }, { pick = "strongest" })
        client:vitals(0.6, 1)
        assert.are.equal("", shown(client, "health"))
        client:vitals(0.4, 1)
        assert.are.equal("13446", shown(client, "health"))
    end)

    it("can count for what it gives on average, or show below a percentage of your own", function()
        local client = start({ [SUPERIOR_HEALING] = 5 }, { when = "average" }) -- 1000: below 75%
        client:vitals(0.74, 1)
        assert.are.equal("3928", shown(client, "health"))
        client = start(
            { [SUPERIOR_HEALING] = 5, [HEALING] = 1, [MANA] = 1 },
            { when = "percent", healthPercent = 40, manaPercent = 60 }
        )
        client:vitals(0.45, 0.65)
        assert.are.equal("", shown(client, "health") .. shown(client, "mana"))
        client:vitals(0.35, 0.55)
        assert.are.equal("3928", shown(client, "health"))
        assert.are.equal("3827", shown(client, "mana"))
    end)

    it("shows when you are low even if it gives more than you can have", function()
        local client = start({ [SUPERIOR_HEALING] = 1 }, nil, { player = { maxHealth = 900 } })
        client:vitals(0.3, 1)
        assert.are.equal("", shown(client, "health"))
        client:vitals(0.15, 1)
        assert.are.equal("3928", shown(client, "health"))
        client.Addon:Set("low", 0)
        client:advance(1)
        assert.are.equal("", shown(client, "health"))
    end)

    it("follows the most you can have", function()
        local client = start({ [SUPERIOR_HEALING] = 5 })
        client:vitals(0.8, 1)
        assert.are.equal("", shown(client, "health"))
        client.maxHealth = 8000
        client:fire("UNIT_MAXHEALTH", "player"):advance(1)
        assert.are.equal("3928", shown(client, "health"))
        client.maxHealth = SECRET
        client:fire("UNIT_MAXHEALTH", "player"):advance(1)
        assert.are.equal("3928", shown(client, "health"), "what it was while the game hides it")
    end)

    it("needs the level, and is left out when you have none", function()
        local client = start({ [SUPERIOR_HEALING] = 5, [HEALING] = 1 }, nil, { player = { level = 34 } })
        client:vitals(0.1, 1)
        assert.are.equal("929", shown(client, "health"))
        client.level = 35
        client:fire("PLAYER_LEVEL_UP"):advance(1)
        assert.are.equal("3928", shown(client, "health"))
        client.bags = {}
        client:fire("BAG_UPDATE_DELAYED"):advance(1)
        assert.are.equal("", shown(client, "health"))
        assert.is_false(client.Addon.slots.health.frame.shown)
    end)

    it("of a share gives that share", function()
        local client = start({ [282011] = 1 }) -- 30%
        client:vitals(0.72, 1)
        assert.are.equal("", shown(client, "health"))
        client:vitals(0.69, 1)
        assert.are.equal("282011", shown(client, "health"))
    end)

    it("for both shows in both places", function()
        local client = start({ [18253] = 1 })
        client:vitals(0.2, 0.2)
        assert.are.equal("18253", shown(client, "health"))
        assert.are.equal("18253", shown(client, "mana"))
    end)

    it("of a battleground shows only there", function()
        local client = start({ [17348] = 1 })
        client:vitals(0.2, 1)
        assert.are.equal("", shown(client, "health"))
        client.instance = "pvp"
        client:fire("PLAYER_ENTERING_WORLD"):advance(1)
        assert.are.equal("17348", shown(client, "health"))
    end)

    it("that puts you to sleep or hurts after shows only when you say so", function()
        local client, Addon = start({ [247242] = 1, [12190] = 1 })
        client:vitals(0.2, 1)
        assert.are.equal("", shown(client, "health"))
        Addon:SetKind("discolored", true)
        client:advance(1)
        assert.are.equal("247242", shown(client, "health"))
    end)
end)

describe("the other things you drink and use", function()
    it("have places of their own, as they cool down apart from potions", function()
        local client = start({ [HEALTHSTONE] = 1, [RUBY] = 1, [SUPERIOR_HEALING] = 1, [MAJOR_MANA] = 1 })
        client:vitals(0.2, 0.2)
        assert.are.equal("3928", shown(client, "health"))
        assert.are.equal("9421", shown(client, "healthstone"))
        assert.are.equal("13444", shown(client, "mana"))
        assert.are.equal("8008", shown(client, "manastone"))
    end)

    it("a rune waits for health enough to pay for it, and some to spare", function()
        local client, Addon = start({ [RUNE] = 3 }) -- 1000 of 4000 and 30%
        client:vitals(1, 0.4)
        assert.are.equal("20520", shown(client, "manastone"))
        client:vitals(0.5, 0.4)
        assert.are.equal("", shown(client, "manastone"))
        Addon:Set("margin", 10)
        client:advance(1)
        assert.are.equal("20520", shown(client, "manastone"))
        client.maxHealth = 900
        client:fire("UNIT_MAXHEALTH", "player"):advance(1)
        client:vitals(0.99, 0.4)
        assert.are.equal("", shown(client, "manastone"), "it could kill you")
        assert.are.same({}, client.errors)
    end)

    it("leave mana out for who has none", function()
        local client = start({ [MAJOR_MANA] = 1 }, nil, { player = { maxMana = 0 } })
        client:vitals(1, 0)
        assert.are.equal("", shown(client, "mana"))
    end)

    it("can be switched off per place", function()
        local client = start({ [HEALTHSTONE] = 1, [SUPERIOR_HEALING] = 1 }, { slots = { health = false } })
        client:vitals(0.2, 1)
        assert.are.equal("", shown(client, "health"))
        assert.are.equal("9421", shown(client, "healthstone"))
        assert.are.same({ "LEFT", client.Addon.frame, "LEFT", 0, 0 }, client.Addon.slots.healthstone.frame.points[1])
    end)
end)

describe("the cooldown", function()
    it("takes the icon away, and brings it back in grey for its last seconds", function()
        local client = start({ [SUPERIOR_HEALING] = 5, [HEALTHSTONE] = 1 })
        client:combat(true):vitals(0.2, 1)
        client:drink(SUPERIOR_HEALING, "potion"):advance(1)
        assert.are.equal("", shown(client, "health"))
        assert.are.equal("9421", shown(client, "healthstone"), "another cooldown")
        client:advance(113)
        assert.are.equal("", shown(client, "health"))
        client:advance(2)
        assert.are.equal("3928 grey", shown(client, "health"))
        assert.are.equal(120, client.Addon.slots.health.layers[1].cooldown.cooldown[2])
        client:advance(5)
        assert.are.equal("3928", shown(client, "health"))
        assert.are.same({}, client.errors)
    end)

    it("can be seen as long as you want", function()
        local client = start({ [SUPERIOR_HEALING] = 5 }, { cooldown = 120 })
        client:vitals(0.2, 1)
        client:drink(SUPERIOR_HEALING, "potion"):advance(1)
        assert.are.equal("3928 grey", shown(client, "health"))
        client:drink(SUPERIOR_HEALING, "potion")
        client.Addon:Set("cooldown", 0)
        client:advance(100)
        assert.are.equal("", shown(client, "health"))
    end)

    it("is not a wand's shot, and may wait for the end of the fight", function()
        local client = start({ [SUPERIOR_HEALING] = 5 })
        client:vitals(0.2, 1)
        client.cooldowns.potion = { client.time, 1.5, 1 }
        client:fire("BAG_UPDATE_COOLDOWN")
        assert.are.equal("3928", shown(client, "health"))
        client.cooldowns.potion = { client.time, 120, 0 }
        client:fire("BAG_UPDATE_COOLDOWN"):advance(200)
        assert.are.equal("", shown(client, "health"))
        client.cooldowns.potion = { SECRET, SECRET, SECRET }
        client:fire("BAG_UPDATE_COOLDOWN")
        assert.are.equal("", shown(client, "health"))
        client.cooldowns.potion = { 0, 0, 1 }
        client:fire("BAG_UPDATE_COOLDOWN")
        assert.are.equal("3928", shown(client, "health"))
    end)

    it("sounds when it is over, in a fight, while you still have one", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 3 })
        client:combat(true):drink(SUPERIOR_HEALING, "potion"):advance(119)
        assert.are.same({}, client.played)
        client:advance(2)
        assert.are.equal(1, #client.played)
        client:combat(false):drink(SUPERIOR_HEALING, "potion"):advance(125)
        assert.are.equal(1, #client.played)
        Addon:Set("soundCombat", false)
        client:drink(SUPERIOR_HEALING, "potion"):advance(125)
        assert.are.equal(1, #client.played, "that was the last one")
        client.bags[SUPERIOR_HEALING] = 2
        client:drink(SUPERIOR_HEALING, "potion"):advance(125)
        assert.are.equal(2, #client.played)
        Addon:Set("sound", "None")
        client:drink(SUPERIOR_HEALING, "potion")
        client.bags[SUPERIOR_HEALING] = 2
        client:fire("BAG_UPDATE_DELAYED"):advance(125)
        assert.are.equal(2, #client.played)
    end)

    it("that ran already when you logged in is known", function()
        local client = start({ [SUPERIOR_HEALING] = 5 }, nil, {
            player = { cooldowns = { potion = { 940, 120, 1 } } },
        })
        client:vitals(0.2, 1)
        assert.are.equal("", shown(client, "health"))
        client:advance(65)
        assert.are.equal("3928", shown(client, "health"))
    end)
end)

describe("the icons", function()
    it("ask for your health and mana at most five times a second, and only for what may show", function()
        local client = start({ [SUPERIOR_HEALING] = 5, [MANA] = 1 })
        client:advance(1)
        client.asked = 0
        for _ = 1, 50 do
            client:fire("UNIT_HEALTH", "player"):fire("UNIT_POWER_UPDATE", "player", "MANA")
        end
        client:advance(1)
        assert.are.equal(2, client.asked)
        client:drink(SUPERIOR_HEALING, "potion"):drink(MANA, "potion"):advance(1)
        client.asked = 0
        client:vitals(0.2, 0.2)
        assert.are.equal(0, client.asked)
        client:fire("UNIT_HEALTH", "party1"):advance(1)
        assert.are.equal(0, client.asked)
    end)

    it("do not blink when something changes in your bags", function()
        local client = start({ [SUPERIOR_HEALING] = 5 })
        client:vitals(0.2, 1)
        client:fire("BAG_UPDATE_DELAYED")
        for _ = 1, 5 do
            client:advance(0.1)
            assert.are.equal("3928", shown(client, "health"))
        end
    end)

    it("say how many you have, when you want", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 5 })
        local count = Addon.slots.health.layers[1].count
        assert.are.equal("5", count.text)
        assert.is_true(count.shown)
        Addon:Set("count", false)
        client:advance(1)
        assert.is_false(count.shown)
    end)

    it("stand in a row or a column, one place for each that you have something for", function()
        local client, Addon = start({ [HEALTHSTONE] = 1, [MANA] = 1 }, { size = 30, gap = 5 })
        assert.are.same({ 65, 30 }, { Addon.frame:GetSize() })
        assert.are.same({ "LEFT", Addon.frame, "LEFT", 35, 0 }, Addon.slots.mana.frame.points[1])
        Addon:Set("column", true)
        client:advance(1)
        assert.are.same({ 30, 65 }, { Addon.frame:GetSize() })
        assert.are.same({ "TOP", Addon.frame, "TOP", 0, -35 }, Addon.slots.mana.frame.points[1])
    end)

    it("show always, or only in a fight; never when you are dead", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 5 })
        client:vitals(0.2, 1)
        assert.are.equal("3928", shown(client, "health"))
        Addon:Set("show", "combat")
        client:advance(1)
        assert.are.equal("", shown(client, "health"))
        client:combat(true):vitals(0.2, 1)
        assert.are.equal("3928", shown(client, "health"))
        client.dead = true
        client:fire("PLAYER_DEAD"):advance(0.3)
        assert.are.equal("", shown(client, "health"))
        client.dead = false
        client:fire("PLAYER_UNGHOST"):advance(0.3)
        assert.are.equal("3928", shown(client, "health"))
        client:combat(false):advance(0.3)
        assert.are.equal("", shown(client, "health"))
    end)

    it("have ElvUI's look with ElvUI", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 5 }, nil, { elvui = true })
        local layer = Addon.slots.health.layers[1]
        assert.are.equal("Default", layer.face.elvTemplate)
        assert.are.equal("elv-font", layer.count.font[1])
        assert.are.same({}, client.errors)
    end)
end)

describe("the example", function()
    it("shows every place that is on, with what you carry or something like it, and goes with a fight", function()
        local client = start({ [SUPERIOR_HEALING] = 5 }, { slots = { mana = false } })
        client:slash("test")
        client:advance(1)
        assert.are.equal("3928", shown(client, "health"))
        assert.are_not.equal("", shown(client, "healthstone"))
        assert.are_not.equal("", shown(client, "manastone"))
        assert.are.equal("", shown(client, "mana"))
        client:combat(true):advance(1)
        assert.are.equal("", shown(client, "health"))
        client:slash("test")
        client:advance(1)
        assert.are.equal("", shown(client, "health"), "not in a fight")
        assert.are.same({}, client.errors)
    end)

    it("shows while you move the icons in Edit Mode, with sliders", function()
        local client, Addon = start({})
        client:loadLayout("Modern"):enterEditMode():advance(1)
        assert.are_not.equal("", shown(client, "health"))
        local size = client:editModeSetting(Addon.frame, "Icon size")
        size.set("Modern", 60)
        assert.are.equal(60, size.get())
        client:exitEditMode():advance(1)
        assert.are.equal("", shown(client, "health"))
        client:moveInEditMode(Addon.frame, "TOP", 10, -20)
        assert.is_truthy(next(Addon.db.profile.places))
    end)
end)

describe("the page of the options", function()
    local function general()
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args
    end

    it("sets what shows", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 5 })
        general().slots.set({ "slots" }, "health", false)
        client:advance(1)
        assert.is_false(general().slots.get({ "slots" }, "health"))
        assert.is_false(Addon.slots.health.frame.shown)
        assert.is_false(general().kinds.get({ "kinds" }, "sleep"))
        general().kinds.set({ "kinds" }, "sleep", true)
        assert.is_true(Addon.db.profile.kinds.sleep)
        local when = general().need.args
        assert.is_true(when.healthPercent.hidden())
        assert.is_true(when.manaPercent.hidden())
        when.when.set({ "need", "when" }, "percent")
        assert.is_false(when.healthPercent.hidden())
        assert.is_true(when.pick.hidden())
        assert.is_true(when.low.hidden())
    end)

    it("plays the sound you pick, the addon's own first", function()
        local client = start({})
        local sound = general().sound.args.sound
        assert.are.equal("Chugalug Cork", sound.get({ "sound", "sound" }))
        assert.is_truthy(sound.values()["Chugalug Cork"])
        assert.is_truthy(LibStub("AceGUI-3.0"):GetWidgetVersion(sound.dialogControl))
        assert(io.open("Sounds/Cork.ogg", "rb")):close()
        sound.set({ "sound", "sound" }, "Chugalug Cork")
        assert.are.same({ "Interface\\AddOns\\Chugalug\\Sounds\\Cork.ogg Master" }, client.played)
    end)

    it("has the font, and the example and ElvUI's mover at a button", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 5 }, nil, { elvui = true })
        local text = general().text.args
        text.font.set({ "text", "font" }, "Friz Quadrata TT")
        assert.are.equal("Friz Quadrata TT", text.font.get({ "text", "font" }))
        assert.is_truthy(text.font.values()["Friz Quadrata TT"])
        assert.is_truthy(LibStub("AceGUI-3.0"):GetWidgetVersion(text.font.dialogControl))
        client:advance(1)
        assert.are_not.equal("elv-font", Addon.slots.health.layers[1].count.font[1])
        general().test.func()
        client:advance(1)
        assert.are.equal("3928", shown(client, "health"))
        general().test.func()
        assert.is_false(general().move.hidden())
        general().move.func()
        assert.is_true(select(2, next(ElvUI[1].CreatedMovers)).mover.shown)
        assert.are.same({ elvui = "ElvUI", editmode = "Edit Mode" }, general().mover.values())
        assert.is_false(general().mover.hidden())
        assert.are.equal("elvui", general().mover.get())
        general().mover.set({ "mover" }, "editmode")
        assert.are.equal(1, client.reloads)
        assert.are.same({}, client.errors)
    end)

    it("starts over with another profile", function()
        local client, Addon = start({ [SUPERIOR_HEALING] = 5 }, { size = 30 })
        Addon.db:SetProfile("Other")
        client:advance(1)
        assert.are.equal(Addon.DEFAULTS.profile.size, Addon.slots.health.frame.width)
    end)
end)
