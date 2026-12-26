-- The in-game tests (InGame/Tests.lua), run here on a stand-in for WoWUnit and the test client, so a
-- test that fails in the game points at the client, not at the test.

local function FakeWoWUnit()
    local groups = {}
    local unit = setmetatable({ groups = groups }, {
        __call = function(_, name, ...)
            local group = { name = name, events = { ... }, tests = {} }
            groups[#groups + 1] = group
            return setmetatable({}, {
                __newindex = function(_, test, run)
                    group.tests[#group.tests + 1] = { name = test, run = run }
                end,
            })
        end,
    })
    function unit.AreEqual(expected, actual)
        if expected ~= actual then error(("expected %s, got %s"):format(tostring(expected), tostring(actual)), 2) end
    end
    function unit.IsTrue(value)
        if not value then error("expected true", 2) end
    end
    unit.Exists = unit.IsTrue
    return unit
end

describe("the in-game tests", function()
    after_each(function()
        _G.WoWUnit = nil
    end)

    it("are left out without WoWUnit", function()
        _G.WoWUnit = nil
        assert.are.same({}, NewClient({ dev = true }):login().errors)
    end)

    for client, era in pairs(CLIENTS) do
        it("run at login, and all pass on the test client: " .. client, function()
            local unit = FakeWoWUnit()
            _G.WoWUnit = unit
            NewClient({ dev = true, era = era }):login()
            assert.are.equal(1, #unit.groups)
            assert.are.equal(TOC_NAME, unit.groups[1].name)
            assert.are.same({ "PLAYER_LOGIN" }, unit.groups[1].events)
            assert.are.equal(5, #unit.groups[1].tests)
            for _, test in ipairs(unit.groups[1].tests) do
                local ok, err = pcall(test.run)
                assert(ok, test.name .. ": " .. tostring(err))
            end
        end)
    end

    it("name everything the client does not know, not only the first", function()
        local unit = FakeWoWUnit()
        _G.WoWUnit = unit
        NewClient({ dev = true }):login()
        _G.Screenshot, _G.C_AddOns.GetAddOnMetadata, _G.UnitHealthPercent = nil, nil, nil
        local iconOf = C_Item.GetItemIconByID
        _G.C_Item.GetItemIconByID = function(id)
            return id ~= 929 and id ~= 3827 and iconOf(id) or nil
        end
        local messages = {}
        for _, test in ipairs(unit.groups[1].tests) do
            local _, message = pcall(test.run)
            messages[test.name] = tostring(message)
        end
        for _, name in ipairs({ "Screenshot", "C_AddOns.GetAddOnMetadata", "UnitHealthPercent" }) do
            assert.is_truthy(messages.CallsExist:find(name, 1, true), name .. " is not in: " .. messages.CallsExist)
        end
        for _, id in ipairs({ "929", "3827" }) do
            assert.is_truthy(messages.ItemsAreKnown:find(id, 1, true), id .. " is not in: " .. messages.ItemsAreKnown)
        end
    end)
end)
