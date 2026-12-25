-- Cherry — LÖVE 11.5 Desktop Virtual Pet (v1 vertical slice)
-- Cleanly wires decoupled simulation core, Win32 overlay adapter, sprites, and UI.

local Sim = require("src.core.simulation")
local storage = require("src.core.storage")
local i18n = require("src.core.i18n")
local sprites = require("src.render.sprites")
local renderer = require("src.render.renderer")
local UI = require("src.ui.panels")

local platform
local sim
local ui
local spr
local font
local smallFont

local AUTOSAVE_INTERVAL = 30.0
local autosaveTimer = AUTOSAVE_INTERVAL
local hiddenByFullscreen = false
local lastClickTime = 0
local lastClickX, lastClickY = 0, 0
local pointerDownX, pointerDownY = 0, 0
local pointerDragged = false
local lastPetMoveX, lastPetMoveY = 0, 0

local smokeFrames = nil
local function syncTrayLabels()
    if not platform then return end
    local lang = sim.state.settings.lang
    platform:setMenuLabels({
        tip = i18n.get(lang, "app_name"),
        show = i18n.get(lang, "menu_show"),
        hide = i18n.get(lang, "menu_hide"),
        pause = i18n.get(lang, "menu_pause"),
        resume = i18n.get(lang, "menu_resume"),
        quit = i18n.get(lang, "menu_quit"),
    })
    platform:setTrayState(sim.state.settings.petVisible, sim.state.settings.trackingPaused)
end

local function saveNow(showToast)
    local ok = storage.save(sim:exportData())
    if ok then
        sim.dirty = false
        if showToast then sim:showToast("saved_toast") end
    end
end

local callbacks = {
    quit = function()
        love.event.quit()
    end,
    saveNow = function()
        saveNow(true)
    end,
    resetSave = function()
        storage.clear()
        sim:resetSave()
        saveNow(false)
        sim:showToast("reset_toast")
        syncTrayLabels()
    end,
    onLanguageChange = function()
        syncTrayLabels()
        saveNow(false)
    end,
}

function love.load()
    for _, a in ipairs(arg or {}) do
        if a == "--test" then
            dofile("tests/test_simulation.lua")
            love.event.quit(0)
            return
        end
    end

    math.randomseed(os.time())

    local useDwm = false
    for _, a in ipairs(arg or {}) do
        if a == "--dwm" then useDwm = true end
    end

    if love.system.getOS() == "Windows" then
        local Win32 = require("src.platform.win32_overlay")
        platform = Win32.new()
        local ok, err = platform:init(love.window.getTitle(), { useDwm = useDwm })
        if not ok then
            -- Fallback gracefully to regular window if Win32 init fails
            local Noop = require("src.platform.noop_platform")
            platform = Noop.new()
            io.stderr:write("Win32 overlay fallback: " .. tostring(err) .. "\n")
        end
    else
        local Noop = require("src.platform.noop_platform")
        platform = Noop.new()
    end

    love.graphics.setDefaultFilter("nearest", "nearest")
    font = love.graphics.newFont(14)
    smallFont = love.graphics.newFont(12)
    spr = sprites.load()

    local bounds, workArea = platform:getBounds()
    sim = Sim.new(bounds)
    sim:setEnvironment(bounds, workArea, {})

    -- Load saved progress if present
    local saved = storage.load()
    if saved then
        sim:loadData(saved)
    end

    ui = UI.new()
    ui:setAssets(font, smallFont, spr)
    syncTrayLabels()

    -- Optional diagnostics / smoke flags:
    --   `love . --diag`  prints overlay status & exits immediately
    --   `love . --smoke` runs 5 real update/draw frames then exits
    for _, a in ipairs(arg or {}) do
        if a == "--diag" then
            local dw, dh = love.graphics.getDimensions()
            print(string.format(
                "DIAG os=%s mode=%s dims=%dx%d bounds=%dx%d workArea=%dx%d raw=%s tray=%s lang=%s level=%d coins=%d",
                love.system.getOS(),
                tostring(platform.mode),
                dw, dh,
                bounds.w, bounds.h,
                workArea.w, workArea.h,
                tostring(platform.rawInputOk),
                tostring(platform.trayOk),
                sim.state.settings.lang,
                sim.state.progression.level,
                sim.state.progression.coins
            ))
            love.event.quit(0)
        elseif a == "--smoke" then
            smokeFrames = 5
        end
    end
end

local function isOverInteractive(x, y)
    if not sim.state.settings.petVisible or hiddenByFullscreen then
        return false
    end
    if ui:isPointInside(x, y) then return true end
    if sim:hitTestPet(x, y) then return true end
    if sim:hitTestBall(x, y) then return true end
    if sim:hitTestFood(x, y) then return true end
    return false
end

function love.update(dt)
    if not platform then return end
    local ev = platform:poll(dt)

    -- Process native tray commands
    for _, cmd in ipairs(ev.commands) do
        if cmd == "toggle_visible" then
            sim:setPetVisible(not sim.state.settings.petVisible)
            syncTrayLabels()
        elseif cmd == "toggle_tracking" then
            sim:toggleTrackingPaused()
            syncTrayLabels()
        elseif cmd == "quit" then
            love.event.quit()
            return
        end
    end

    -- Auto-hide and pause rendering during fullscreen apps/games on primary monitor
    hiddenByFullscreen = ev.fullscreenActive
    local shouldShow = sim.state.settings.petVisible and not hiddenByFullscreen
    platform:setOverlayVisible(shouldShow)
    platform:setTrayState(sim.state.settings.petVisible, sim.state.settings.trackingPaused)

    -- Update environment surfaces if refreshed
    if ev.ledges then
        local bounds, workArea = platform:getBounds()
        sim:setEnvironment(bounds, workArea, ev.ledges)
    end

    -- Record strictly anonymous event COUNTS (even while hidden or paused, sim handles pause)
    if ev.keyCount > 0 or ev.clickCount > 0 then
        sim:recordActivity(ev.keyCount, ev.clickCount)
    end

    -- If hidden by fullscreen app, skip heavy UI/animation stepping
    if not shouldShow then
        return
    end

    -- Update cursor hover & dynamic click-through using real desktop cursor
    local cx, cy = platform:getCursorPos()
    ui:setHover(cx, cy)

    if sim.draggingPet then
        sim:updateDragPet(cx, cy)
        platform:setClickThrough(false)
    elseif sim.draggingBall then
        sim:updateDragBall(cx, cy)
        platform:setClickThrough(false)
    else
        platform:setClickThrough(not isOverInteractive(cx, cy))
        -- Gentle petting when rubbing cursor back and forth over the slime
        if sim:hitTestPet(cx, cy) then
            local move = math.abs(cx - lastPetMoveX) + math.abs(cy - lastPetMoveY)
            if move > 3 then
                sim.pettingAccum = sim.pettingAccum + move
                if sim.pettingAccum > 180 then
                    sim.pettingAccum = 0
                    sim:petAt(cx, cy)
                end
            end
        else
            sim.pettingAccum = 0
        end
        lastPetMoveX, lastPetMoveY = cx, cy
    end

    sim:update(dt)

    -- Autosave every 30s if dirty
    autosaveTimer = autosaveTimer - dt
    if autosaveTimer <= 0 then
        autosaveTimer = AUTOSAVE_INTERVAL
        if sim.dirty then
            saveNow(false)
        end
    end

    if smokeFrames then
        smokeFrames = smokeFrames - 1
        if smokeFrames <= 0 then
            print(string.format(
                "SMOKE OK mode=%s ledges=%d pet=(%d,%d) fullscreen=%s",
                tostring(platform.mode),
                #sim.ledges,
                math.floor(sim.state.pet.x),
                math.floor(sim.state.pet.y),
                tostring(hiddenByFullscreen)
            ))
            love.event.quit(0)
        end
    end
end

function love.mousepressed(x, y, button)
    if hiddenByFullscreen or not sim.state.settings.petVisible then return end

    if button == 1 then
        if ui:handleMousePressed(x, y, 1) then
            return
        end
        pointerDownX, pointerDownY = x, y
        pointerDragged = false
        if sim:hitTestBall(x, y) then
            sim:startDragBall(x, y)
            return
        end
        if sim:hitTestPet(x, y) then
            sim:startDragPet(x, y)
            return
        end
    elseif button == 2 then
        if sim:hitTestPet(x, y) then
            ui:openContextMenu(x, y, sim.workArea)
            return
        end
        ui:closeContextMenu()
    end
end

function love.mousemoved(x, y)
    if sim.draggingPet or sim.draggingBall then
        local dist = math.abs(x - pointerDownX) + math.abs(y - pointerDownY)
        if dist > 8 then
            pointerDragged = true
        end
    end
end

function love.mousereleased(x, y, button)
    if button ~= 1 then return end
    if sim.draggingPet then
        sim:endDragPet()
        if not pointerDragged then
            sim:petAt(x, y)
        end
    elseif sim.draggingBall then
        sim:endDragBall()
    end
    lastClickTime = love.timer.getTime()
    lastClickX, lastClickY = x, y
end

function love.draw()
    if not platform then return end
    if platform.mode == "colorkey" then
        love.graphics.clear(1, 0, 1, 1)
    else
        love.graphics.clear(0, 0, 0, 0)
    end

    if hiddenByFullscreen or not sim.state.settings.petVisible then
        return
    end

    renderer.draw(sim, spr, font, platform.mode == "colorkey")
    ui:draw(sim, callbacks)
end

local function logCrash(msg)
    local line = os.date("[%Y-%m-%d %H:%M:%S] ") .. tostring(msg) .. "\n"
    pcall(function()
        love.filesystem.append("crash.log", line)
    end)
    if love.filesystem and not love.filesystem.isFused() then
        local src = love.filesystem.getSource()
        if src and src ~= "" then
            local f = io.open(src .. "/crash.log", "a")
            if f then
                f:write(line)
                f:close()
            end
        end
    end
end

function love.errorhandler(msg)
    local tb = debug.traceback(tostring(msg), 2)
    logCrash("ERROR: " .. tb)
    if platform then
        pcall(function() platform:shutdown() end)
    end
    io.stderr:write(tb .. "\n")
    return function() return 1 end
end

function love.quit()
    if sim then
        saveNow(false)
    end
    if platform then
        platform:shutdown()
    end
end
