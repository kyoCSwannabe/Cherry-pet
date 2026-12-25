-- Headless verification tests for Cherry pure-Lua modules.
-- Runs inside `lovec.exe` via `& "C:\Program Files\LOVE\lovec.exe" . --test`.

local json = require("src.core.json")
local i18n = require("src.core.i18n")
local items = require("src.core.items")
local Sim = require("src.core.simulation")

local passed = 0
local failed = 0

local function assertEq(actual, expected, name)
    if actual ~= expected then
        failed = failed + 1
        print(string.format("FAIL [%s]: expected %s, got %s", name, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end

local function assertTrue(cond, name)
    if not cond then
        failed = failed + 1
        print("FAIL [" .. name .. "]: condition was false")
    else
        passed = passed + 1
    end
end

-- 1. JSON round-trip (including Spanish accents)
local sample = {
    version = 1,
    text = "¡Hola Cherry! ¿Cómo estás? Árbol, niño, pingüino.",
    arr = { 1, 2, 3 },
    flag = true,
    num = 42.5,
}
local enc = json.encode(sample)
local dec, derr = json.decode(enc)
assertTrue(dec ~= nil, "json.decode succeeds: " .. tostring(derr))
assertEq(dec.text, sample.text, "json preserves Spanish UTF-8")
assertEq(dec.arr[2], 2, "json array round-trip")
assertEq(dec.flag, true, "json bool round-trip")
assertEq(dec.num, 42.5, "json float round-trip")

-- 2. i18n EN / ES key parity & Cherry branding
assertEq(i18n.get("en", "app_name"), "Cherry", "EN app name is Cherry")
assertEq(i18n.get("es", "app_name"), "Cherry", "ES app name is Cherry")
local enKeys = 0
for k in pairs(i18n.strings.en) do
    enKeys = enKeys + 1
    assertTrue(type(i18n.strings.es[k]) == "string", "es has key " .. k)
end
for k in pairs(i18n.strings.es) do
    assertTrue(type(i18n.strings.en[k]) == "string", "en has key " .. k)
end
assertTrue(enKeys > 40, "i18n has complete Cherry strings")

-- 3. Expanded Cherry catalog check
assertEq(#items.hats, 4, "catalog has 4 hats")
assertEq(#items.foods, 4, "catalog has 4 foods")
assertEq(#items.toys, 3, "catalog has 3 toys")
assertTrue(items.findHat("cherry_bow") ~= nil, "cherry_bow hat exists")
assertTrue(items.findFood("cherry_pie") ~= nil, "cherry_pie food exists")
assertTrue(items.findToy("mini_tire") ~= nil, "mini_tire toy exists")

-- 4. Simulation core: activity rewards + anti-spam cap + pause toggle
local sim = Sim.new({ x = 0, y = 0, w = 1280, h = 720 })
sim:setEnvironment({ x = 0, y = 0, w = 1280, h = 720 }, { x = 0, y = 0, w = 1280, h = 680 }, {})
local startCoins = sim.state.progression.coins
local accepted = sim:recordActivity(50, 0)
assertEq(accepted, 16, "anti-spam bucket caps burst at 16 events")
assertEq(sim.state.progression.totalKeyEvents, 16, "key events recorded")
assertTrue(sim.state.progression.coins > startCoins, "coins earned from activity")

sim:toggleTrackingPaused()
local whilePaused = sim:recordActivity(5, 5)
assertEq(whilePaused, 0, "no events accepted while paused")
sim:toggleTrackingPaused()

-- 5. Need multiplier & never-dies rule
sim.state.needs.hunger = 0
sim.state.needs.mood = 0
sim.state.needs.energy = 0
sim:update(10)
assertEq(sim:getRewardMultiplier(), 0.25, "low needs drop multiplier to 0.25x")
assertTrue(sim:isGrumpy(), "Cherry becomes grumpy when needs low")
assertEq(sim.state.needs.hunger, 0, "hunger clamps at 0 without death")

-- 6. Buy & equip hats, drop themed food, buy & spawn themed toy
sim.state.progression.coins = 300
assertTrue(sim:buyHat("cherry_bow"), "can buy cherry_bow")
assertEq(sim.state.inventory.equippedHat, "cherry_bow", "cherry_bow auto-equips")
assertTrue(sim:buyHat("cat_ears"), "can buy cat_ears")
assertEq(sim.state.inventory.equippedHat, "cat_ears", "cat_ears auto-equips")
sim:toggleEquipHat("cherry_bow")
assertEq(sim.state.inventory.equippedHat, "cherry_bow", "can switch back to cherry_bow")
sim:toggleEquipHat("cherry_bow")
assertEq(sim.state.inventory.equippedHat, nil, "toggle unequips hat")
sim:toggleEquipHat("cherry_bow")

assertTrue(sim:buyFood("cherry_pie"), "can buy cherry_pie")
assertTrue(sim:dropFood("cherry_pie", sim.state.pet.x, sim.state.pet.y - 10), "can drop cherry_pie")
assertTrue(sim:getTotalFoodCount() >= 4, "total food helper counts all foods")

assertTrue(sim:buyToy("mini_tire"), "can buy mini_tire")
assertTrue(sim:spawnBall(nil, nil, "mini_tire"), "can spawn mini_tire")
assertEq(sim.ball.itemId, "mini_tire", "active toy tracks mini_tire")

-- 7. Window ledge landing physics
sim:setEnvironment(
    { x = 0, y = 0, w = 1280, h = 720 },
    { x = 0, y = 0, w = 1280, h = 680 },
    { { id = "win_1", x = 200, y = 400, w = 400 } }
)
sim.state.pet.x = 350
sim.state.pet.y = 380
sim.state.pet.vx = 0
sim.state.pet.vy = 100
sim.state.pet.grounded = false
for _ = 1, 20 do sim:update(0.05) end
assertEq(sim.state.pet.y, 400, "Cherry lands on top of window ledge")
assertEq(sim.state.pet.surfaceId, "win_1", "Cherry tracks ledge surface id")

-- Removing the ledge drops Cherry down to taskbar floor
sim:setEnvironment({ x = 0, y = 0, w = 1280, h = 720 }, { x = 0, y = 0, w = 1280, h = 680 }, {})
for _ = 1, 40 do sim:update(0.05) end
assertEq(sim.state.pet.y, 680, "Cherry falls to taskbar floor when ledge disappears")

-- 8. Save export/load round-trip via JSON
local exported = sim:exportData()
local savedJson = json.encode(exported)
local loaded = json.decode(savedJson)
local sim2 = Sim.new()
sim2:loadData(loaded)
assertEq(sim2.state.inventory.equippedHat, "cherry_bow", "loaded save keeps equipped hat")
assertEq(sim2.state.inventory.activeToy, "mini_tire", "loaded save keeps active toy")
assertEq(sim2.state.progression.totalKeyEvents, 16, "loaded save keeps event counts")

print(string.format("TESTS DONE: %d passed, %d failed", passed, failed))
if failed > 0 then
    error("Tests failed: " .. failed)
end
