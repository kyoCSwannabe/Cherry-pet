-- Pure-Lua Cherry desktop pet simulation core (zero LÖVE or Win32 dependencies).
-- Designed to run identically on desktop overlay, mobile, or headless tests.

local items = require("src.core.items")

local Sim = {}
Sim.__index = Sim

local GRAVITY = 1500
local PET_WIDTH = 108  -- tightly frames 48x48 Cherry sprite at 3x scale
local PET_HEIGHT = 112
local BALL_RADIUS = 16
local FOOD_RADIUS = 14

-- Anti-spam cap for anonymous keyboard/mouse activity events
local MAX_EVENTS_PER_SEC = 12
local BUCKET_CAPACITY = 16
local XP_PER_KEY = 1.0
local XP_PER_CLICK = 1.5
local COIN_PER_KEY = 0.25
local COIN_PER_CLICK = 0.40
local COMBO_WINDOW = 2.0

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function xpForNextLevel(level)
    return math.floor(40 + (level - 1) * 25 + (level - 1) * (level - 1) * 4)
end

function Sim.defaultState()
    return {
        version = 1,
        settings = {
            lang = "en",
            trackingPaused = false,
            petVisible = true,
        },
        progression = {
            level = 1,
            xp = 0,
            coins = 40, -- starter allowance so user can try Cherry's shop right away
            totalKeyEvents = 0,
            totalMouseClicks = 0,
        },
        needs = {
            hunger = 80,
            mood = 80,
            energy = 85,
        },
        inventory = {
            ownedHats = {},
            equippedHat = nil,
            foodCounts = {
                berry = 3,
                boba_tea = 1,
                cherry_pie = 1,
                ramen = 0,
            },
            ownedToys = {
                ball = true,
                mini_tire = false,
                paper_star = false,
            },
            activeToy = "ball",
        },
        pet = {
            x = 400,
            y = 300,
            vx = 0,
            vy = 0,
            facing = 1,
            state = "idle",
            grounded = false,
            surfaceId = nil,
        },
    }
end

function Sim.new(bounds)
    local self = setmetatable({}, Sim)
    self.bounds = bounds or { x = 0, y = 0, w = 1280, h = 720 }
    self.workArea = { x = self.bounds.x, y = self.bounds.y, w = self.bounds.w, h = self.bounds.h - 40 }
    self.ledges = {} -- extra window top edges: { id, x, y, w }

    self.state = Sim.defaultState()
    self:placeOnFloor()

    -- Transient runtime state (not saved)
    self.time = 0
    self.stateTimer = 2.0
    self.blinkTimer = 3.0
    self.isBlinking = false
    self.squashX = 1.0
    self.squashY = 1.0
    self.hopPhase = 0

    -- Input reward & combo juice
    self.eventBucket = BUCKET_CAPACITY
    self.combo = 0
    self.comboTimer = 0
    self.coinFraction = 0
    self.xpFraction = 0
    self.tapAnimTimer = 0
    self.glowIntensity = 0

    -- Direct interaction
    self.draggingPet = false
    self.draggingBall = false
    self.dragOffsetX = 0
    self.dragOffsetY = 0
    self.dragSamples = {}
    self.pettingAccum = 0
    self.pettingCooldown = 0

    -- World props
    self.foods = {} -- { id, x, y, vx, vy, grounded, radius, itemId }
    self.ball = nil -- { x, y, vx, vy, radius, grounded, rot, vrot }
    self.particles = {} -- { x, y, vx, vy, life, maxLife, kind, text, color }
    self.nextPropId = 1

    -- Dirty flag for storage autosave
    self.dirty = false
    self.lastToast = nil
    self.lastToastTimer = 0

    return self
end

function Sim:getPetSize()
    return PET_WIDTH, PET_HEIGHT
end

function Sim:setEnvironment(bounds, workArea, ledges)
    if bounds then self.bounds = bounds end
    if workArea then self.workArea = workArea end
    if ledges then self.ledges = ledges end

    -- Keep pet inside horizontal monitor bounds if resolution changed
    local p = self.state.pet
    local minX = self.bounds.x + PET_WIDTH * 0.5
    local maxX = self.bounds.x + self.bounds.w - PET_WIDTH * 0.5
    p.x = clamp(p.x, minX, math.max(minX, maxX))
    local floorY = self:getFloorY()
    if p.y > floorY then
        p.y = floorY
        p.vy = 0
        p.grounded = true
    end
end

function Sim:getFloorY()
    return self.workArea.y + self.workArea.h
end

function Sim:placeOnFloor()
    local p = self.state.pet
    p.x = self.workArea.x + self.workArea.w * 0.65
    p.y = self:getFloorY()
    p.vx = 0
    p.vy = 0
    p.grounded = true
    p.surfaceId = "taskbar"
end

function Sim:loadData(data)
    if type(data) ~= "table" then return end
    local def = Sim.defaultState()

    if type(data.settings) == "table" then
        if data.settings.lang == "en" or data.settings.lang == "es" then
            self.state.settings.lang = data.settings.lang
        end
        if type(data.settings.trackingPaused) == "boolean" then
            self.state.settings.trackingPaused = data.settings.trackingPaused
        end
        if type(data.settings.petVisible) == "boolean" then
            self.state.settings.petVisible = data.settings.petVisible
        end
    end

    if type(data.progression) == "table" then
        local pr = self.state.progression
        pr.level = math.max(1, math.floor(tonumber(data.progression.level) or def.progression.level))
        pr.xp = math.max(0, tonumber(data.progression.xp) or def.progression.xp)
        pr.coins = math.max(0, math.floor(tonumber(data.progression.coins) or def.progression.coins))
        pr.totalKeyEvents = math.max(0, math.floor(tonumber(data.progression.totalKeyEvents) or 0))
        pr.totalMouseClicks = math.max(0, math.floor(tonumber(data.progression.totalMouseClicks) or 0))
    end

    if type(data.needs) == "table" then
        local n = self.state.needs
        n.hunger = clamp(tonumber(data.needs.hunger) or def.needs.hunger, 0, 100)
        n.mood = clamp(tonumber(data.needs.mood) or def.needs.mood, 0, 100)
        n.energy = clamp(tonumber(data.needs.energy) or def.needs.energy, 0, 100)
    end

    if type(data.inventory) == "table" then
        local inv = self.state.inventory
        inv.ownedHats = {}
        if type(data.inventory.ownedHats) == "table" then
            for _, hatId in ipairs(data.inventory.ownedHats) do
                if items.findHat(hatId) then
                    inv.ownedHats[#inv.ownedHats + 1] = hatId
                end
            end
        end
        inv.equippedHat = nil
        if type(data.inventory.equippedHat) == "string" and self:ownsHat(data.inventory.equippedHat) then
            inv.equippedHat = data.inventory.equippedHat
        end
        inv.foodCounts = { berry = 0, boba_tea = 0, cherry_pie = 0, ramen = 0 }
        if type(data.inventory.foodCounts) == "table" then
            for k, v in pairs(data.inventory.foodCounts) do
                if items.findFood(k) then
                    inv.foodCounts[k] = math.max(0, math.floor(tonumber(v) or 0))
                end
            end
        end
        inv.ownedToys = { ball = false, mini_tire = false, paper_star = false }
        if type(data.inventory.ownedToys) == "table" then
            for k, v in pairs(data.inventory.ownedToys) do
                if items.findToy(k) then
                    inv.ownedToys[k] = v == true
                end
            end
        end
        inv.activeToy = (type(data.inventory.activeToy) == "string" and inv.ownedToys[data.inventory.activeToy])
            and data.inventory.activeToy or "ball"
    end

    if type(data.pet) == "table" then
        local p = self.state.pet
        p.x = tonumber(data.pet.x) or p.x
        p.y = tonumber(data.pet.y) or p.y
        p.facing = (data.pet.facing == -1) and -1 or 1
        p.vx, p.vy = 0, 0
        p.grounded = false
        p.state = "fall"
    end

    self:setEnvironment(self.bounds, self.workArea, self.ledges)
    self.dirty = false
end

function Sim:exportData()
    local inv = self.state.inventory
    local hatsCopy = {}
    for i, id in ipairs(inv.ownedHats) do hatsCopy[i] = id end
    local foodCopy = {}
    for k, v in pairs(inv.foodCounts) do foodCopy[k] = v end
    local toyCopy = {}
    for k, v in pairs(inv.ownedToys) do toyCopy[k] = v end

    return {
        version = 1,
        settings = {
            lang = self.state.settings.lang,
            trackingPaused = self.state.settings.trackingPaused,
            petVisible = self.state.settings.petVisible,
        },
        progression = {
            level = self.state.progression.level,
            xp = math.floor(self.state.progression.xp),
            coins = math.floor(self.state.progression.coins),
            totalKeyEvents = self.state.progression.totalKeyEvents,
            totalMouseClicks = self.state.progression.totalMouseClicks,
        },
        needs = {
            hunger = math.floor(self.state.needs.hunger * 10) / 10,
            mood = math.floor(self.state.needs.mood * 10) / 10,
            energy = math.floor(self.state.needs.energy * 10) / 10,
        },
        inventory = {
            ownedHats = hatsCopy,
            equippedHat = inv.equippedHat,
            foodCounts = foodCopy,
            ownedToys = toyCopy,
            activeToy = inv.activeToy or "ball",
        },
        pet = {
            x = math.floor(self.state.pet.x),
            y = math.floor(self.state.pet.y),
            facing = self.state.pet.facing,
        },
    }
end

function Sim:resetSave()
    self.state = Sim.defaultState()
    self.foods = {}
    self.ball = nil
    self.particles = {}
    self.combo = 0
    self.comboTimer = 0
    self.coinFraction = 0
    self.xpFraction = 0
    self:placeOnFloor()
    self.dirty = true
end

function Sim:getXpToNext()
    return xpForNextLevel(self.state.progression.level)
end

-- Reward multiplier driven by current needs (never kills the pet)
function Sim:getRewardMultiplier()
    local n = self.state.needs
    local avg = (n.hunger + n.mood + n.energy) / 3
    if avg >= 60 then
        return 1.0
    elseif avg >= 30 then
        return 0.6
    else
        return 0.25
    end
end

function Sim:isGrumpy()
    local n = self.state.needs
    return n.hunger < 25 or n.mood < 25
end

function Sim:isSleepy()
    return self.state.needs.energy < 25 or self.state.pet.state == "sleep"
end

function Sim:ownsHat(hatId)
    for _, id in ipairs(self.state.inventory.ownedHats) do
        if id == hatId then return true end
    end
    return false
end

function Sim:buyHat(hatId)
    local hat = items.findHat(hatId)
    if not hat then return false, "invalid" end
    if self:ownsHat(hatId) then return false, "owned" end
    if self.state.progression.coins < hat.price then
        return false, "not_enough_coins"
    end
    self.state.progression.coins = self.state.progression.coins - hat.price
    self.state.inventory.ownedHats[#self.state.inventory.ownedHats + 1] = hatId
    self.state.inventory.equippedHat = hatId
    self:spawnParticle("sparkle", self.state.pet.x, self.state.pet.y - PET_HEIGHT * 0.7)
    self.dirty = true
    return true
end

function Sim:toggleEquipHat(hatId)
    if not self:ownsHat(hatId) then return false end
    if self.state.inventory.equippedHat == hatId then
        self.state.inventory.equippedHat = nil
    else
        self.state.inventory.equippedHat = hatId
    end
    self.squashX, self.squashY = 1.18, 0.85
    self.dirty = true
    return true
end

function Sim:buyFood(foodId)
    local food = items.findFood(foodId)
    if not food then return false, "invalid" end
    if self.state.progression.coins < food.price then
        return false, "not_enough_coins"
    end
    self.state.progression.coins = self.state.progression.coins - food.price
    self.state.inventory.foodCounts[foodId] = (self.state.inventory.foodCounts[foodId] or 0) + 1
    self.dirty = true
    return true
end

function Sim:getTotalFoodCount()
    local total = 0
    for _, f in ipairs(items.foods) do
        total = total + (self.state.inventory.foodCounts[f.id] or 0)
    end
    return total
end

function Sim:getFirstAvailableFood()
    for _, f in ipairs(items.foods) do
        if (self.state.inventory.foodCounts[f.id] or 0) > 0 then
            return f.id
        end
    end
    return nil
end

function Sim:dropFood(foodId, x, y)
    foodId = foodId or self:getFirstAvailableFood()
    if not foodId then return false end
    local count = self.state.inventory.foodCounts[foodId] or 0
    if count <= 0 then return false end
    self.state.inventory.foodCounts[foodId] = count - 1

    local p = self.state.pet
    local spawnX = x or clamp(p.x + p.facing * 95, self.workArea.x + 32, self.workArea.x + self.workArea.w - 32)
    local spawnY = y or math.max(self.workArea.y + 40, p.y - 165)
    self.foods[#self.foods + 1] = {
        id = self.nextPropId,
        itemId = foodId,
        x = spawnX,
        y = spawnY,
        vx = (math.random() - 0.5) * 80,
        vy = -120,
        radius = FOOD_RADIUS,
        grounded = false,
    }
    self.nextPropId = self.nextPropId + 1
    self.dirty = true
    return true
end

function Sim:buyToy(toyId)
    local toy = items.findToy(toyId)
    if not toy then return false, "invalid" end
    if self.state.inventory.ownedToys[toyId] then return false, "owned" end
    if self.state.progression.coins < toy.price then
        return false, "not_enough_coins"
    end
    self.state.progression.coins = self.state.progression.coins - toy.price
    self.state.inventory.ownedToys[toyId] = true
    self.state.inventory.activeToy = toyId
    self.dirty = true
    return true
end

function Sim:spawnBall(x, y, toyId)
    toyId = toyId or self.state.inventory.activeToy or "ball"
    if not self.state.inventory.ownedToys[toyId] then
        -- Fallback to any owned toy
        toyId = nil
        for _, t in ipairs(items.toys) do
            if self.state.inventory.ownedToys[t.id] then
                toyId = t.id
                break
            end
        end
    end
    if not toyId then return false end
    local def = items.findToy(toyId)
    self.state.inventory.activeToy = toyId

    local p = self.state.pet
    local bx = x or clamp(p.x + p.facing * 115, self.workArea.x + 40, self.workArea.x + self.workArea.w - 40)
    local by = y or math.max(self.workArea.y + 40, p.y - 160)
    self.ball = {
        itemId = toyId,
        x = bx,
        y = by,
        vx = (p.facing == 1 and 185 or -185),
        vy = -270,
        radius = BALL_RADIUS,
        grounded = false,
        rot = 0,
        vrot = 3.5,
        bounciness = (def and def.bounciness) or 0.72,
    }
    return true
end

function Sim:toggleTrackingPaused()
    self.state.settings.trackingPaused = not self.state.settings.trackingPaused
    self.dirty = true
    return self.state.settings.trackingPaused
end

function Sim:setLanguage(lang)
    if lang == "en" or lang == "es" then
        self.state.settings.lang = lang
        self.dirty = true
    end
end

function Sim:setPetVisible(visible)
    self.state.settings.petVisible = not not visible
    self.dirty = true
end

function Sim:showToast(key)
    self.lastToast = key
    self.lastToastTimer = 2.0
end

function Sim:spawnParticle(kind, x, y, text, color)
    local vx = (math.random() - 0.5) * 40
    local vy = -55 - math.random() * 25
    if kind == "heart" then
        vy = -45
    elseif kind == "coin" or kind == "xp" then
        vx = (math.random() - 0.5) * 20
        vy = -50
    elseif kind == "sparkle" then
        vx = (math.random() - 0.5) * 90
        vy = -70 - math.random() * 50
    end
    self.particles[#self.particles + 1] = {
        kind = kind,
        x = x,
        y = y,
        vx = vx,
        vy = vy,
        life = 0,
        maxLife = (kind == "text" and 1.1 or 0.9),
        text = text,
        color = color,
    }
end

-- Process strictly anonymous event COUNTS from global keyboard/mouse activity.
-- No key codes, scan codes, characters, or button identities are accepted here.
function Sim:recordActivity(keyCount, clickCount)
    keyCount = math.max(0, math.floor(keyCount or 0))
    clickCount = math.max(0, math.floor(clickCount or 0))
    if keyCount == 0 and clickCount == 0 then return 0 end
    if self.state.settings.trackingPaused then return 0 end

    local pr = self.state.progression
    local accepted = 0
    local mult = self:getRewardMultiplier()

    local function consumeEvent(baseXp, baseCoin, isClick)
        if self.eventBucket < 1 then
            return false
        end
        self.eventBucket = self.eventBucket - 1
        accepted = accepted + 1
        if isClick then
            pr.totalMouseClicks = pr.totalMouseClicks + 1
        else
            pr.totalKeyEvents = pr.totalKeyEvents + 1
        end
        self.xpFraction = self.xpFraction + baseXp * mult
        self.coinFraction = self.coinFraction + baseCoin * mult
        return true
    end

    for _ = 1, keyCount do
        if not consumeEvent(XP_PER_KEY, COIN_PER_KEY, false) then break end
    end
    for _ = 1, clickCount do
        if not consumeEvent(XP_PER_CLICK, COIN_PER_CLICK, true) then break end
    end

    if accepted > 0 then
        self.combo = math.min(999, self.combo + accepted)
        self.comboTimer = COMBO_WINDOW
        self.tapAnimTimer = 0.22
        self.glowIntensity = math.min(1.0, self.glowIntensity + 0.18 * accepted)
        self.squashX = 1.16
        self.squashY = 0.84

        -- Tiny energy nudge wakes a sleepy slime gently when working
        if self.state.pet.state == "sleep" and self.combo >= 6 then
            self.state.pet.state = "idle"
            self.stateTimer = 2.0
        end

        -- Flush integer XP
        local gainXp = math.floor(self.xpFraction)
        if gainXp > 0 then
            self.xpFraction = self.xpFraction - gainXp
            self:addXp(gainXp)
        end

        -- Flush integer coins
        local gainCoins = math.floor(self.coinFraction)
        if gainCoins > 0 then
            self.coinFraction = self.coinFraction - gainCoins
            pr.coins = pr.coins + gainCoins
            self:spawnParticle("text", self.state.pet.x + (math.random() - 0.5) * 32, self.state.pet.y - PET_HEIGHT * 0.85, "+" .. gainCoins .. "c", { 1, 0.86, 0.25, 1 })
        end

        self.dirty = true
    end

    return accepted
end

function Sim:addXp(amount)
    local pr = self.state.progression
    pr.xp = pr.xp + amount
    local leveled = false
    while pr.xp >= xpForNextLevel(pr.level) do
        pr.xp = pr.xp - xpForNextLevel(pr.level)
        pr.level = pr.level + 1
        pr.coins = pr.coins + 10
        leveled = true
    end
    if leveled then
        local p = self.state.pet
        self:spawnParticle("text", p.x, p.y - PET_HEIGHT - 14, "LVL " .. pr.level .. "!", { 0.45, 1.0, 0.6, 1 })
        for _ = 1, 6 do
            self:spawnParticle("sparkle", p.x + (math.random() - 0.5) * 40, p.y - PET_HEIGHT * 0.5)
        end
    end
    self.dirty = true
end

function Sim:petAt(x, y)
    local p = self.state.pet
    if self.pettingCooldown > 0 then return false end
    local dx = x - p.x
    local dy = y - (p.y - PET_HEIGHT * 0.42)
    if math.abs(dx) <= PET_WIDTH * 0.5 and math.abs(dy) <= PET_HEIGHT * 0.5 then
        self.state.needs.mood = clamp(self.state.needs.mood + 5, 0, 100)
        self.pettingCooldown = 0.55
        self.squashX = 1.24
        self.squashY = 0.78
        if p.grounded and p.state ~= "drag" then
            p.state = "pet"
            self.stateTimer = 0.9
        end
        self:spawnParticle("heart", p.x + (math.random() - 0.5) * 26, p.y - PET_HEIGHT * 0.8)
        self.dirty = true
        return true
    end
    return false
end

function Sim:hitTestPet(x, y)
    local p = self.state.pet
    local halfW = PET_WIDTH * 0.45
    local top = p.y - PET_HEIGHT * 0.88
    local bottom = p.y + 4
    return x >= p.x - halfW and x <= p.x + halfW and y >= top and y <= bottom
end

function Sim:hitTestBall(x, y)
    if not self.ball then return false end
    local dx = x - self.ball.x
    local dy = y - self.ball.y
    return (dx * dx + dy * dy) <= (self.ball.radius + 8) * (self.ball.radius + 8)
end

function Sim:hitTestFood(x, y)
    for _, f in ipairs(self.foods) do
        local dx = x - f.x
        local dy = y - f.y
        if (dx * dx + dy * dy) <= (f.radius + 8) * (f.radius + 8) then
            return true
        end
    end
    return false
end

function Sim:startDragPet(x, y)
    local p = self.state.pet
    self.draggingPet = true
    self.dragOffsetX = p.x - x
    self.dragOffsetY = p.y - y
    self.dragSamples = { { x = x, y = y, t = self.time } }
    p.state = "drag"
    p.grounded = false
    p.vx, p.vy = 0, 0
end

function Sim:updateDragPet(x, y)
    if not self.draggingPet then return end
    local p = self.state.pet
    local newX = x + self.dragOffsetX
    local newY = y + self.dragOffsetY
    p.x = clamp(newX, self.bounds.x + 24, self.bounds.x + self.bounds.w - 24)
    p.y = clamp(newY, self.bounds.y + 24, self:getFloorY())
    self.dragSamples[#self.dragSamples + 1] = { x = x, y = y, t = self.time }
    if #self.dragSamples > 6 then
        table.remove(self.dragSamples, 1)
    end
end

function Sim:endDragPet()
    if not self.draggingPet then return end
    self.draggingPet = false
    local p = self.state.pet
    local vx, vy = self:computeThrowVelocity()
    p.vx = clamp(vx, -900, 900)
    p.vy = clamp(vy, -900, 900)
    p.state = "fall"
    p.grounded = false
    self.dragSamples = {}
    self.dirty = true
end

function Sim:startDragBall(x, y)
    if not self.ball then return end
    self.draggingBall = true
    self.dragOffsetX = self.ball.x - x
    self.dragOffsetY = self.ball.y - y
    self.dragSamples = { { x = x, y = y, t = self.time } }
    self.ball.vx, self.ball.vy = 0, 0
    self.ball.grounded = false
end

function Sim:updateDragBall(x, y)
    if not self.draggingBall or not self.ball then return end
    self.ball.x = clamp(x + self.dragOffsetX, self.bounds.x + BALL_RADIUS, self.bounds.x + self.bounds.w - BALL_RADIUS)
    self.ball.y = clamp(y + self.dragOffsetY, self.bounds.y + BALL_RADIUS, self:getFloorY() - BALL_RADIUS)
    self.dragSamples[#self.dragSamples + 1] = { x = x, y = y, t = self.time }
    if #self.dragSamples > 6 then
        table.remove(self.dragSamples, 1)
    end
end

function Sim:endDragBall()
    if not self.draggingBall or not self.ball then return end
    self.draggingBall = false
    local vx, vy = self:computeThrowVelocity()
    self.ball.vx = clamp(vx, -1200, 1200)
    self.ball.vy = clamp(vy, -1200, 1200)
    self.ball.vrot = self.ball.vx * 0.015
    self.dragSamples = {}
end

function Sim:computeThrowVelocity()
    local s = self.dragSamples
    if #s < 2 then return 0, 0 end
    local first = s[1]
    local last = s[#s]
    local dt = last.t - first.t
    if dt < 0.01 then return 0, 0 end
    return (last.x - first.x) / dt, (last.y - first.y) / dt
end

-- Find the highest valid surface (window ledge or taskbar floor) crossed between prevY and nextY
function Sim:findLandingSurface(x, prevY, nextY, halfWidth)
    local floorY = self:getFloorY()
    local bestY = nil
    local bestId = nil

    if nextY >= floorY then
        bestY = floorY
        bestId = "taskbar"
    end

    -- Check open window ledges only when moving downward
    if nextY >= prevY then
        for _, ledge in ipairs(self.ledges) do
            if x >= ledge.x - halfWidth * 0.35 and x <= ledge.x + ledge.w + halfWidth * 0.35 then
                if prevY <= ledge.y + 8 and nextY >= ledge.y then
                    if not bestY or ledge.y < bestY then
                        bestY = ledge.y
                        bestId = ledge.id
                    end
                end
            end
        end
    end

    return bestY, bestId
end

function Sim:isStillSupported(x, y, halfWidth)
    if math.abs(y - self:getFloorY()) <= 3 then
        return true, "taskbar"
    end
    for _, ledge in ipairs(self.ledges) do
        if math.abs(y - ledge.y) <= 4 and x >= ledge.x - halfWidth * 0.35 and x <= ledge.x + ledge.w + halfWidth * 0.35 then
            return true, ledge.id
        end
    end
    return false, nil
end

function Sim:update(dt)
    if dt > 0.1 then dt = 0.1 end
    self.time = self.time + dt

    -- Refill anti-spam token bucket
    self.eventBucket = math.min(BUCKET_CAPACITY, self.eventBucket + MAX_EVENTS_PER_SEC * dt)

    -- Cooldowns & animations
    if self.pettingCooldown > 0 then self.pettingCooldown = self.pettingCooldown - dt end
    if self.tapAnimTimer > 0 then self.tapAnimTimer = self.tapAnimTimer - dt end
    if self.lastToastTimer > 0 then
        self.lastToastTimer = self.lastToastTimer - dt
        if self.lastToastTimer <= 0 then self.lastToast = nil end
    end
    if self.comboTimer > 0 then
        self.comboTimer = self.comboTimer - dt
        if self.comboTimer <= 0 then
            self.combo = 0
        end
    end
    self.glowIntensity = math.max(0, self.glowIntensity - dt * 1.1)

    -- Smooth squash/stretch return
    local k = math.min(1, dt * 14)
    self.squashX = self.squashX + (1.0 - self.squashX) * k
    self.squashY = self.squashY + (1.0 - self.squashY) * k

    -- Blinking
    self.blinkTimer = self.blinkTimer - dt
    if self.blinkTimer <= 0 then
        if self.isBlinking then
            self.isBlinking = false
            self.blinkTimer = 2.4 + math.random() * 3.5
        else
            self.isBlinking = true
            self.blinkTimer = 0.12
        end
    end

    -- Gentle need decay while app is running (never kills pet)
    local n = self.state.needs
    n.hunger = clamp(n.hunger - 0.12 * dt, 0, 100)
    n.mood = clamp(n.mood - 0.08 * dt, 0, 100)
    if self.state.pet.state == "sleep" then
        n.energy = clamp(n.energy + 3.2 * dt, 0, 100)
    else
        n.energy = clamp(n.energy - 0.06 * dt, 0, 100)
    end

    -- Update props & pet
    self:updateFoods(dt)
    self:updateBall(dt)
    self:updatePet(dt)
    self:updateParticles(dt)
end

function Sim:updateFoods(dt)
    local minX = self.workArea.x + 16
    local maxX = self.workArea.x + self.workArea.w - 16
    for i = #self.foods, 1, -1 do
        local f = self.foods[i]
        if not f.grounded then
            local prevY = f.y + f.radius
            f.vy = f.vy + GRAVITY * dt
            f.x = f.x + f.vx * dt
            f.y = f.y + f.vy * dt
            if f.x < minX then f.x = minX; f.vx = -f.vx * 0.4 end
            if f.x > maxX then f.x = maxX; f.vx = -f.vx * 0.4 end
            local landY = self:findLandingSurface(f.x, prevY, f.y + f.radius, f.radius)
            if landY then
                f.y = landY - f.radius
                if math.abs(f.vy) > 120 then
                    f.vy = -f.vy * 0.35
                    f.vx = f.vx * 0.65
                else
                    f.vy = 0
                    f.vx = 0
                    f.grounded = true
                end
            end
        else
            local ok = self:isStillSupported(f.x, f.y + f.radius, f.radius)
            if not ok then f.grounded = false end
        end
    end
end

function Sim:updateBall(dt)
    local b = self.ball
    if not b or self.draggingBall then return end
    local minX = self.bounds.x + b.radius
    local maxX = self.bounds.x + self.bounds.w - b.radius
    local minY = self.bounds.y + b.radius

    local prevY = b.y + b.radius
    b.vy = b.vy + GRAVITY * dt
    b.x = b.x + b.vx * dt
    b.y = b.y + b.vy * dt
    b.rot = b.rot + b.vrot * dt

    if b.x < minX then
        b.x = minX; b.vx = -b.vx * 0.72; b.vrot = b.vx * 0.015
    elseif b.x > maxX then
        b.x = maxX; b.vx = -b.vx * 0.72; b.vrot = b.vx * 0.015
    end
    if b.y < minY then
        b.y = minY; b.vy = -b.vy * 0.72
    end

    local landY = self:findLandingSurface(b.x, prevY, b.y + b.radius, b.radius)
    local bounce = b.bounciness or 0.72
    if landY then
        b.y = landY - b.radius
        if math.abs(b.vy) > 95 then
            b.vy = -b.vy * bounce
            b.vx = b.vx * 0.88
            b.vrot = b.vx * 0.02
            b.grounded = false
        else
            b.vy = 0
            b.vx = b.vx * (1 - math.min(1, dt * 2.2))
            b.vrot = b.vx * 0.02
            b.grounded = true
        end
    else
        b.grounded = false
    end
end

function Sim:updatePet(dt)
    local p = self.state.pet
    if self.draggingPet then return end

    local halfW = PET_WIDTH * 0.36
    local minX = self.workArea.x + halfW + 8
    local maxX = self.workArea.x + self.workArea.w - halfW - 8

    -- Physics when airborne
    if not p.grounded then
        local prevY = p.y
        p.vy = p.vy + GRAVITY * dt
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        if p.x < minX then p.x = minX; p.vx = -p.vx * 0.45 end
        if p.x > maxX then p.x = maxX; p.vx = -p.vx * 0.45 end
        if p.y < self.bounds.y + PET_HEIGHT then
            p.y = self.bounds.y + PET_HEIGHT
            p.vy = math.abs(p.vy) * 0.35
        end
        local landY, surfId = self:findLandingSurface(p.x, prevY, p.y, halfW)
        if landY then
            p.y = landY
            local impact = math.abs(p.vy)
            p.vy = 0
            p.vx = 0
            p.grounded = true
            p.surfaceId = surfId
            p.state = "idle"
            self.stateTimer = 1.4
            local sq = clamp(impact / 900, 0.08, 0.35)
            self.squashX = 1.0 + sq
            self.squashY = 1.0 - sq
        end
        return
    end

    -- Verify ledge didn't move or close underneath the slime
    local supported, surfId = self:isStillSupported(p.x, p.y, halfW)
    if not supported then
        p.grounded = false
        p.state = "fall"
        p.surfaceId = nil
        return
    end
    p.surfaceId = surfId

    -- Priority 1: walk toward dropped food on roughly the same elevation
    if #self.foods > 0 and p.state ~= "sleep" then
        local targetFood = self.foods[1]
        local foodIdx = 1
        for i, f in ipairs(self.foods) do
            if math.abs(f.x - p.x) < math.abs(targetFood.x - p.x) then
                targetFood = f
                foodIdx = i
            end
        end
        local dx = targetFood.x - p.x
        local dy = (targetFood.y + targetFood.radius) - p.y
        if math.abs(dy) < 40 then
            p.facing = (dx >= 0) and 1 or -1
            if math.abs(dx) < 34 then
                local def = items.findFood(targetFood.itemId)
                if def then
                    self.state.needs.hunger = clamp(self.state.needs.hunger + def.hungerRestore, 0, 100)
                    self.state.needs.mood = clamp(self.state.needs.mood + def.moodRestore, 0, 100)
                    self.state.needs.energy = clamp(self.state.needs.energy + def.energyRestore, 0, 100)
                end
                table.remove(self.foods, foodIdx)
                self.squashX = 1.25
                self.squashY = 0.78
                self:spawnParticle("heart", p.x, p.y - PET_HEIGHT * 0.85)
                self:spawnParticle("text", p.x, p.y - PET_HEIGHT - 6, "Yum!", { 1, 0.7, 0.8, 1 })
                p.state = "eat"
                self.stateTimer = 0.8
                self.dirty = true
                return
            else
                p.state = "walk"
                p.x = clamp(p.x + p.facing * 95 * dt, minX, maxX)
                self.hopPhase = self.hopPhase + dt * 9
                return
            end
        end
    end

    -- Priority 2: chase and bat nearby bouncy ball
    if self.ball and p.state ~= "sleep" and self.state.needs.energy > 10 then
        local dx = self.ball.x - p.x
        local dy = (self.ball.y + self.ball.radius) - p.y
        if math.abs(dx) < 280 and math.abs(dy) < 70 then
            p.facing = (dx >= 0) and 1 or -1
            if math.abs(dx) < 42 and math.abs(dy) < 36 then
                local toyDef = items.findToy(self.ball.itemId or "ball")
                self.ball.vx = p.facing * (240 + math.random() * 140)
                self.ball.vy = -290 - math.random() * 140
                self.ball.grounded = false
                self.ball.vrot = self.ball.vx * 0.02
                self.state.needs.mood = clamp(self.state.needs.mood + ((toyDef and toyDef.moodRestore) or 10) * 0.5, 0, 100)
                self.state.needs.energy = clamp(self.state.needs.energy - ((toyDef and toyDef.energyCost) or 3) * 0.4, 0, 100)
                self.squashX, self.squashY = 0.86, 1.2
                self:spawnParticle("sparkle", self.ball.x, self.ball.y)
                self.dirty = true
                return
            elseif self.ball.grounded then
                p.state = "walk"
                p.x = clamp(p.x + p.facing * 105 * dt, minX, maxX)
                self.hopPhase = self.hopPhase + dt * 10
                return
            end
        end
    end

    -- Normal AI state machine
    self.stateTimer = self.stateTimer - dt
    if p.state == "walk" then
        local speed = 58
        p.x = p.x + p.facing * speed * dt
        self.hopPhase = self.hopPhase + dt * 7
        -- Keep inside ledge edges if standing on a window ledge
        local nextSupported = self:isStillSupported(p.x + p.facing * 14, p.y, halfW)
        if p.x <= minX then
            p.x = minX; p.facing = 1
        elseif p.x >= maxX then
            p.x = maxX; p.facing = -1
        elseif not nextSupported then
            p.facing = -p.facing
        end
        if self.stateTimer <= 0 then
            p.state = "idle"
            self.stateTimer = 1.6 + math.random() * 2.5
        end
    elseif p.state == "sleep" then
        if self.stateTimer <= 0 and self.state.needs.energy > 55 then
            p.state = "idle"
            self.stateTimer = 2.0
        end
    else -- idle, pet, eat
        if self.stateTimer <= 0 then
            if self.state.needs.energy < 22 then
                p.state = "sleep"
                self.stateTimer = 8.0 + math.random() * 6.0
            elseif math.random() < 0.62 then
                p.state = "walk"
                p.facing = (math.random() < 0.5) and -1 or 1
                self.stateTimer = 2.0 + math.random() * 3.5
            else
                p.state = "idle"
                self.stateTimer = 1.5 + math.random() * 3.0
            end
        end
    end
end

function Sim:updateParticles(dt)
    for i = #self.particles, 1, -1 do
        local pt = self.particles[i]
        pt.life = pt.life + dt
        pt.x = pt.x + pt.vx * dt
        pt.y = pt.y + pt.vy * dt
        if pt.kind == "sparkle" then
            pt.vy = pt.vy + 180 * dt
        end
        if pt.life >= pt.maxLife then
            table.remove(self.particles, i)
        end
    end
end

return Sim
