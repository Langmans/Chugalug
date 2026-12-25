-- The development screenshots (Core\Dev.lua), only in a copy straight from the repository.

---The development box of the options, as AceConfig gets it.
---@return table
local function devOptions()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(TOC_NAME, "dialog", "test-1").args.general.args.dev
end

---A logged-in repository copy with the dev screenshots switched on.
---@return table
local function devClient()
    local client = NewClient({ dev = true }):login()
    devOptions().args.on.set({}, true)
    return client
end

---Opens the options window, or closes it, through the slash command.
---@param client table
local function toggle(client)
    client:slash("options")
end

describe("the dev screenshots", function()
    it("are switched off at first", function()
        local client = NewClient({ dev = true }):login()
        assert.is_false(devOptions().args.on.get())
        toggle(client)
        client:advance(1)
        assert.are.equal(0, client.screenshots)
    end)

    it("say the kind in grey, then take one screenshot a moment later", function()
        local client = devClient()
        client.Addon:OpenOptions()
        assert.is_true(client:printedContains("|cff888888[" .. TOC_NAME .. " dev] options window|r"))
        assert.are.equal(0, client.screenshots)
        client:advance(0.5)
        assert.are.equal(1, client.screenshots)
    end)

    it("take each kind once, until forgotten", function()
        local client = devClient()
        toggle(client)
        toggle(client)
        client:advance(3)
        toggle(client)
        toggle(client)
        assert.are.equal(1, client.screenshots)
        devOptions().args.forget.func()
        toggle(client)
        client:advance(1)
        assert.are.equal(2, client.screenshots)
    end)

    it("wait two seconds between screenshots: a kind too soon is taken the next time", function()
        local client = devClient()
        toggle(client)
        toggle(client)
        devOptions().args.forget.func()
        toggle(client)
        toggle(client)
        assert.are.equal(1, client.screenshots)
        client:advance(2)
        toggle(client)
        client:advance(0.5)
        assert.are.equal(2, client.screenshots)
    end)

    it("are not in a release", function()
        local client = NewClient():login()
        assert.is_nil(client.Addon.DevOptions)
    end)
end)

describe("the dev screenshot of the example", function()
    it("is taken when the command shows it", function()
        local client = devClient()
        client:slash("test")
        client:advance(1)
        assert.is_true(client:printedContains("dev] example"))
        assert.are.equal(1, client.screenshots)
    end)
end)

describe("the dev screenshots of a fight", function()
    it("are of the icons that come up, of a moment well into it, and of the end of a cooldown", function()
        local client = devClient()
        client.bags = { [3928] = 5 }
        client:fire("BAG_UPDATE_DELAYED")
        client:advance(5)
        assert.are.equal(0, client.screenshots)
        client:combat(true)
        client:advance(3)
        client:fire("BAG_UPDATE_DELAYED")
        client:advance(12)
        client.Addon:PlayReady()
        client:advance(3)
        for _, kind in ipairs({ "in a fight: health", "well into a fight", "ready again" }) do
            assert.is_true(client:printedContains("dev] " .. kind), kind)
        end
        assert.are.equal(3, client.screenshots)
    end)

    it("are not of a fight that was over soon", function()
        local client = devClient()
        client:combat(true)
        client:combat(false)
        client:advance(15)
        assert.are.equal(0, client.screenshots)
    end)

    it("are of the example while frames are moved", function()
        local client = devClient()
        client.Addon:SetEditing(false)
        client.Addon:SetEditing(true)
        client:advance(1)
        assert.are.equal(1, client.screenshots)
    end)
end)
