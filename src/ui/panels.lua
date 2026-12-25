-- Cherry-themed floating context menu and tabbed Shop / Closet / Stats / Settings panels.
local i18n = require("src.core.i18n")
local items = require("src.core.items")

local UI = {}
UI.__index = UI

local MENU_W = 166
local MENU_ITEM_H = 26
local PANEL_W = 304

-- Cohesive Cherry Blossom / Biker Rose palette (matches Cherry's 48x48 sprite)
local THEME = {
    panelBg      = { 0.14, 0.08, 0.12, 1 },
    panelBorder  = { 0.85, 0.33, 0.55, 1 },
    cardBg       = { 0.21, 0.12, 0.18, 1 },
    divider      = { 0.42, 0.18, 0.30, 1 },
    header       = { 1.00, 0.78, 0.86, 1 },
    text         = { 0.98, 0.94, 0.96, 1 },
    subtext      = { 0.84, 0.68, 0.76, 1 },
    coins        = { 1.00, 0.88, 0.40, 1 },
    mintAccent   = { 0.66, 0.90, 0.87, 1 },
    btn          = { 0.27, 0.15, 0.23, 1 },
    btnHover     = { 0.40, 0.22, 0.33, 1 },
    btnPrimary   = { 0.79, 0.25, 0.50, 1 },
    btnPrimaryH  = { 0.92, 0.36, 0.60, 1 },
    btnDanger    = { 0.72, 0.16, 0.24, 1 },
    btnDangerH   = { 0.90, 0.24, 0.34, 1 },
    btnDisabled  = { 0.19, 0.12, 0.17, 1 },
    txtDisabled  = { 0.56, 0.44, 0.50, 1 },
    menuHover    = { 0.78, 0.26, 0.48, 1 },
    barBg        = { 0.09, 0.05, 0.08, 1 },
    barHunger    = { 0.98, 0.56, 0.42, 1 },
    barMood      = { 0.92, 0.36, 0.60, 1 },
    barEnergy    = { 0.66, 0.90, 0.87, 1 },
}

function UI.new()
    return setmetatable({
        menuOpen = false,
        menuX = 0,
        menuY = 0,
        activePanel = nil, -- nil | "shop" | "closet" | "stats" | "settings"
        shopTab = "foods", -- "foods" | "hats" | "toys"
        panelX = 120,
        panelY = 120,
        resetConfirm = false,
        buttons = {},
        hitRects = {},
        hoverX = -1,
        hoverY = -1,
        font = nil,
        smallFont = nil,
        spr = nil,
    }, UI)
end

function UI:setAssets(font, smallFont, spr)
    self.font = font
    self.smallFont = smallFont
    self.spr = spr
end

function UI:clampPos(x, y, w, h, workArea)
    local cx = math.max(workArea.x + 8, math.min(x, workArea.x + workArea.w - w - 8))
    local cy = math.max(workArea.y + 8, math.min(y, workArea.y + workArea.h - h - 8))
    return cx, cy
end

function UI:openContextMenu(x, y, workArea)
    local h = 8 * MENU_ITEM_H + 10
    self.menuX, self.menuY = self:clampPos(x, y - h, MENU_W, h, workArea)
    self.menuOpen = true
end

function UI:closeContextMenu()
    self.menuOpen = false
end

function UI:openPanel(name, sim)
    self.activePanel = name
    self.resetConfirm = false
    self.menuOpen = false
    local wa = sim.workArea
    local px = sim.state.pet.x - PANEL_W * 0.5
    local py = sim.state.pet.y - 430
    self.panelX, self.panelY = self:clampPos(px, py, PANEL_W, 330, wa)
end

function UI:closePanel()
    self.activePanel = nil
    self.resetConfirm = false
end

function UI:setHover(x, y)
    self.hoverX = x
    self.hoverY = y
end

function UI:isPointInside(x, y)
    for _, r in ipairs(self.hitRects) do
        if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
            return true
        end
    end
    return false
end

local function inRect(x, y, rx, ry, rw, rh)
    return x >= rx and x <= rx + rw and y >= ry and y <= ry + rh
end

local function drawPanelBox(x, y, w, h)
    love.graphics.setColor(THEME.panelBg)
    love.graphics.rectangle("fill", x, y, w, h)
    love.graphics.setColor(THEME.panelBorder)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, w, h)
    love.graphics.setLineWidth(1)
end

local function addButton(self, x, y, w, h, label, action, style)
    local hovered = inRect(self.hoverX, self.hoverY, x, y, w, h)
    local bg = hovered and THEME.btnHover or THEME.btn
    local fg = THEME.text
    if style == "primary" then
        bg = hovered and THEME.btnPrimaryH or THEME.btnPrimary
    elseif style == "danger" then
        bg = hovered and THEME.btnDangerH or THEME.btnDanger
    elseif style == "disabled" then
        bg = THEME.btnDisabled
        fg = THEME.txtDisabled
    end

    love.graphics.setColor(bg)
    love.graphics.rectangle("fill", x, y, w, h)
    love.graphics.setColor(fg)
    local f = self.smallFont or love.graphics.getFont()
    love.graphics.setFont(f)
    local tw = f:getWidth(label)
    local th = f:getHeight()
    love.graphics.print(label, math.floor(x + (w - tw) * 0.5), math.floor(y + (h - th) * 0.5))

    if style ~= "disabled" and action then
        self.buttons[#self.buttons + 1] = { x = x, y = y, w = w, h = h, action = action }
    end
end

local function drawBar(x, y, w, h, frac, color)
    frac = math.max(0, math.min(1, frac))
    love.graphics.setColor(THEME.barBg)
    love.graphics.rectangle("fill", x, y, w, h)
    if frac > 0 then
        love.graphics.setColor(color)
        love.graphics.rectangle("fill", x + 1, y + 1, (w - 2) * frac, h - 2)
    end
end

function UI:draw(sim, callbacks)
    local lang = sim.state.settings.lang
    local t = function(k) return i18n.get(lang, k) end
    local f = self.font or love.graphics.getFont()
    local sf = self.smallFont or f

    self.buttons = {}
    self.hitRects = {}

    if self.activePanel then
        local x, y = self.panelX, self.panelY
        local w = PANEL_W
        local h = 326
        if self.activePanel == "shop" then
            h = (self.shopTab == "toys") and 286 or 334
        elseif self.activePanel == "closet" then
            h = 304
        elseif self.activePanel == "stats" then
            h = 282
        elseif self.activePanel == "settings" then
            h = 266
        end

        x, y = self:clampPos(x, y, w, h, sim.workArea)
        self.panelX, self.panelY = x, y

        drawPanelBox(x, y, w, h)
        self.hitRects[#self.hitRects + 1] = { x = x, y = y, w = w, h = h }

        love.graphics.setFont(f)
        love.graphics.setColor(THEME.header)
        love.graphics.print(t("panel_" .. self.activePanel), x + 14, y + 10)
        addButton(self, x + w - 34, y + 8, 24, 22, t("close"), function()
            self:closePanel()
        end)

        love.graphics.setColor(THEME.divider)
        love.graphics.rectangle("fill", x + 10, y + 36, w - 20, 1)

        if self.activePanel == "shop" then
            self:drawShop(sim, x, y + 44, w, t, sf)
        elseif self.activePanel == "closet" then
            self:drawCloset(sim, x, y + 44, w, t, sf)
        elseif self.activePanel == "stats" then
            self:drawStats(sim, x, y + 44, w, t, sf)
        elseif self.activePanel == "settings" then
            self:drawSettings(sim, x, y + 44, w, t, sf, callbacks)
        end
    end

    if self.menuOpen then
        local totalFood = sim:getTotalFoodCount()
        local menuItems = {
            { label = t("menu_feed") .. " (" .. totalFood .. ")", action = function()
                if not sim:dropFood() then
                    sim:showToast("no_food")
                    self.shopTab = "foods"
                    self:openPanel("shop", sim)
                else
                    self:closeContextMenu()
                end
            end },
            { label = t("menu_ball"), action = function()
                sim:spawnBall()
                self:closeContextMenu()
            end },
            { label = t("menu_shop"), action = function() self:openPanel("shop", sim) end },
            { label = t("menu_closet"), action = function() self:openPanel("closet", sim) end },
            { label = t("menu_stats"), action = function() self:openPanel("stats", sim) end },
            { label = t("menu_settings"), action = function() self:openPanel("settings", sim) end },
            { label = sim.state.settings.trackingPaused and t("menu_resume") or t("menu_pause"), action = function()
                sim:toggleTrackingPaused()
                self:closeContextMenu()
            end },
            { label = t("menu_quit"), action = function()
                if callbacks and callbacks.quit then callbacks.quit() end
            end },
        }

        local h = #menuItems * MENU_ITEM_H + 10
        local mx, my = self:clampPos(self.menuX, self.menuY, MENU_W, h, sim.workArea)
        self.menuX, self.menuY = mx, my

        drawPanelBox(mx, my, MENU_W, h)
        self.hitRects[#self.hitRects + 1] = { x = mx, y = my, w = MENU_W, h = h }

        love.graphics.setFont(sf)
        for i, item in ipairs(menuItems) do
            local iy = my + 5 + (i - 1) * MENU_ITEM_H
            local hovered = inRect(self.hoverX, self.hoverY, mx + 4, iy, MENU_W - 8, MENU_ITEM_H - 2)
            if hovered then
                love.graphics.setColor(THEME.menuHover)
                love.graphics.rectangle("fill", mx + 4, iy, MENU_W - 8, MENU_ITEM_H - 2)
            end
            love.graphics.setColor(THEME.text)
            love.graphics.print(item.label, mx + 12, iy + 5)
            self.buttons[#self.buttons + 1] = {
                x = mx + 4, y = iy, w = MENU_W - 8, h = MENU_ITEM_H - 2, action = item.action,
            }
        end
    end

    if sim.lastToast then
        local msg = t(sim.lastToast)
        love.graphics.setFont(sf)
        local tw = sf:getWidth(msg)
        local tx = sim.state.pet.x - tw * 0.5 - 10
        local ty = sim.state.pet.y - 144
        love.graphics.setColor(THEME.panelBg)
        love.graphics.rectangle("fill", tx, ty, tw + 20, 22)
        love.graphics.setColor(THEME.panelBorder)
        love.graphics.rectangle("line", tx, ty, tw + 20, 22)
        love.graphics.setColor(THEME.coins)
        love.graphics.print(msg, tx + 10, ty + 4)
    end
end

function UI:drawShop(sim, x, y, w, t, sf)
    love.graphics.setFont(sf)
    love.graphics.setColor(THEME.coins)
    love.graphics.print(t("coins_label") .. ": " .. sim.state.progression.coins, x + 14, y)
    y = y + 22

    -- Category tabs
    local tabW = math.floor((w - 32) / 3)
    local tabs = {
        { id = "foods", key = "tab_foods" },
        { id = "hats",  key = "tab_hats" },
        { id = "toys",  key = "tab_toys" },
    }
    for i, tb in ipairs(tabs) do
        local tx = x + 12 + (i - 1) * (tabW + 4)
        local active = self.shopTab == tb.id
        addButton(self, tx, y, tabW, 24, t(tb.key), function()
            self.shopTab = tb.id
        end, active and "primary" or "normal")
    end
    y = y + 32

    local rowH = 52
    if self.shopTab == "foods" then
        for _, food in ipairs(items.foods) do
            local count = sim.state.inventory.foodCounts[food.id] or 0
            love.graphics.setColor(THEME.cardBg)
            love.graphics.rectangle("fill", x + 12, y, w - 24, rowH)
            local icon = self.spr and self.spr.foods[food.id]
            if icon then
                love.graphics.setColor(1, 1, 1, 1)
                love.graphics.draw(icon, x + 18, y + 10, 0, 2, 2)
            end
            love.graphics.setColor(THEME.text)
            love.graphics.print(t(food.nameKey) .. " (" .. count .. ")", x + 56, y + 8)
            love.graphics.setColor(THEME.subtext)
            love.graphics.print(food.price .. " c  +" .. food.hungerRestore .. "H +" .. food.moodRestore .. "M", x + 56, y + 28)

            addButton(self, x + w - 74, y + 6, 56, 19, t("buy"), function()
                if not sim:buyFood(food.id) then sim:showToast("not_enough_coins") end
            end, sim.state.progression.coins >= food.price and "primary" or "disabled")
            addButton(self, x + w - 74, y + 27, 56, 19, t("drop"), function()
                if not sim:dropFood(food.id) then sim:showToast("no_food") end
            end, count > 0 and "normal" or "disabled")
            y = y + rowH + 6
        end
    elseif self.shopTab == "hats" then
        for _, hat in ipairs(items.hats) do
            local owns = sim:ownsHat(hat.id)
            local equipped = sim.state.inventory.equippedHat == hat.id
            love.graphics.setColor(THEME.cardBg)
            love.graphics.rectangle("fill", x + 12, y, w - 24, rowH)
            local icon = self.spr and self.spr.hats[hat.id]
            if icon then
                love.graphics.setColor(1, 1, 1, 1)
                love.graphics.draw(icon, x + 18, y + 10, 0, 2, 2)
            end
            love.graphics.setColor(THEME.text)
            love.graphics.print(t(hat.nameKey), x + 56, y + 8)
            love.graphics.setColor(THEME.subtext)
            love.graphics.print(owns and (equipped and t("equipped") or t("owned")) or (hat.price .. " c"), x + 56, y + 28)

            if owns then
                addButton(self, x + w - 84, y + 14, 66, 24, equipped and t("unequip") or t("equip"), function()
                    sim:toggleEquipHat(hat.id)
                end, equipped and "normal" or "primary")
            else
                addButton(self, x + w - 84, y + 14, 66, 24, t("buy"), function()
                    if not sim:buyHat(hat.id) then sim:showToast("not_enough_coins") end
                end, sim.state.progression.coins >= hat.price and "primary" or "disabled")
            end
            y = y + rowH + 6
        end
    elseif self.shopTab == "toys" then
        for _, toy in ipairs(items.toys) do
            local owns = sim.state.inventory.ownedToys[toy.id]
            love.graphics.setColor(THEME.cardBg)
            love.graphics.rectangle("fill", x + 12, y, w - 24, rowH)
            local icon = self.spr and self.spr.toys[toy.id]
            if icon then
                love.graphics.setColor(1, 1, 1, 1)
                love.graphics.draw(icon, x + 18, y + 10, 0, 2, 2)
            end
            love.graphics.setColor(THEME.text)
            love.graphics.print(t(toy.nameKey), x + 56, y + 8)
            love.graphics.setColor(THEME.subtext)
            love.graphics.print(owns and t("owned") or (toy.price .. " c"), x + 56, y + 28)

            if owns then
                addButton(self, x + w - 84, y + 14, 66, 24, t("use"), function()
                    sim:spawnBall(nil, nil, toy.id)
                end, "normal")
            else
                addButton(self, x + w - 84, y + 14, 66, 24, t("buy"), function()
                    if not sim:buyToy(toy.id) then sim:showToast("not_enough_coins") end
                end, sim.state.progression.coins >= toy.price and "primary" or "disabled")
            end
            y = y + rowH + 6
        end
    end
end

function UI:drawCloset(sim, x, y, w, t, sf)
    love.graphics.setFont(sf)
    local rowH = 54
    for _, hat in ipairs(items.hats) do
        local ownsHat = sim:ownsHat(hat.id)
        local equipped = sim.state.inventory.equippedHat == hat.id

        love.graphics.setColor(THEME.cardBg)
        love.graphics.rectangle("fill", x + 12, y, w - 24, rowH)
        local icon = self.spr and self.spr.hats[hat.id]
        if icon then
            love.graphics.setColor(1, 1, 1, ownsHat and 1 or 0.35)
            love.graphics.draw(icon, x + 18, y + 11, 0, 2, 2)
        end
        love.graphics.setColor(THEME.text)
        love.graphics.print(t(hat.nameKey), x + 58, y + 9)
        love.graphics.setColor(THEME.subtext)
        love.graphics.print(ownsHat and (equipped and t("equipped") or t("owned")) or t("locked"), x + 58, y + 29)

        if ownsHat then
            addButton(self, x + w - 88, y + 15, 70, 24, equipped and t("unequip") or t("equip"), function()
                sim:toggleEquipHat(hat.id)
            end, equipped and "normal" or "primary")
        end
        y = y + rowH + 6
    end
end

function UI:drawStats(sim, x, y, w, t, sf)
    local pr = sim.state.progression
    local n = sim.state.needs
    local xpNext = sim:getXpToNext()
    love.graphics.setFont(sf)

    love.graphics.setColor(THEME.text)
    love.graphics.print(t("level_label") .. " " .. pr.level, x + 14, y)
    love.graphics.setColor(THEME.coins)
    local coinTxt = t("coins_label") .. ": " .. pr.coins
    love.graphics.print(coinTxt, x + w - sf:getWidth(coinTxt) - 14, y)
    y = y + 20

    love.graphics.setColor(THEME.subtext)
    love.graphics.print(t("xp_label") .. ": " .. math.floor(pr.xp) .. " / " .. xpNext, x + 14, y)
    y = y + 16
    drawBar(x + 14, y, w - 28, 10, pr.xp / xpNext, THEME.mintAccent)
    y = y + 20

    local bars = {
        { label = t("hunger_label"), val = n.hunger, color = THEME.barHunger },
        { label = t("mood_label"),   val = n.mood,   color = THEME.barMood },
        { label = t("energy_label"), val = n.energy, color = THEME.barEnergy },
    }
    for _, b in ipairs(bars) do
        love.graphics.setColor(THEME.text)
        love.graphics.print(b.label, x + 14, y)
        love.graphics.print(math.floor(b.val) .. "%", x + w - 46, y)
        y = y + 16
        drawBar(x + 14, y, w - 28, 10, b.val / 100, b.color)
        y = y + 18
    end

    y = y + 4
    love.graphics.setColor(THEME.text)
    love.graphics.print(t("mult_label") .. ": " .. string.format("%.2fx", sim:getRewardMultiplier()), x + 14, y)
    y = y + 18
    love.graphics.print(t("keys_label") .. ": " .. pr.totalKeyEvents, x + 14, y)
    y = y + 18
    love.graphics.print(t("clicks_label") .. ": " .. pr.totalMouseClicks, x + 14, y)
    y = y + 18
    love.graphics.setColor(sim.state.settings.trackingPaused and { 1, 0.72, 0.28, 1 } or THEME.mintAccent)
    love.graphics.print(sim.state.settings.trackingPaused and t("tracking_off") or t("tracking_on"), x + 14, y)
end

function UI:drawSettings(sim, x, y, w, t, sf, callbacks)
    love.graphics.setFont(sf)

    love.graphics.setColor(THEME.text)
    love.graphics.print(t("language_label"), x + 14, y + 4)
    local isEn = sim.state.settings.lang == "en"
    addButton(self, x + 124, y, 74, 24, t("lang_en"), function()
        sim:setLanguage("en")
        if callbacks and callbacks.onLanguageChange then callbacks.onLanguageChange() end
    end, isEn and "primary" or "normal")
    addButton(self, x + 204, y, 80, 24, t("lang_es"), function()
        sim:setLanguage("es")
        if callbacks and callbacks.onLanguageChange then callbacks.onLanguageChange() end
    end, (not isEn) and "primary" or "normal")
    y = y + 38

    local paused = sim.state.settings.trackingPaused
    addButton(self, x + 14, y, w - 28, 26, paused and t("menu_resume") or t("menu_pause"), function()
        sim:toggleTrackingPaused()
    end, paused and "primary" or "normal")
    y = y + 36

    love.graphics.setColor(THEME.subtext)
    love.graphics.printf(t("privacy_note"), x + 14, y, w - 28, "left")
    y = y + 58

    addButton(self, x + 14, y, w - 28, 26, t("save_now"), function()
        if callbacks and callbacks.saveNow then callbacks.saveNow() end
    end, "normal")
    y = y + 34

    if not self.resetConfirm then
        addButton(self, x + 14, y, w - 28, 26, t("reset_save"), function()
            self.resetConfirm = true
        end, "danger")
    else
        addButton(self, x + 14, y, (w - 36) * 0.5, 26, t("reset_confirm"), function()
            self.resetConfirm = false
            if callbacks and callbacks.resetSave then callbacks.resetSave() end
        end, "danger")
        addButton(self, x + 22 + (w - 36) * 0.5, y, (w - 36) * 0.5, 26, t("cancel"), function()
            self.resetConfirm = false
        end, "normal")
    end
end

function UI:handleMousePressed(x, y, button)
    if button ~= 1 then return false end
    for i = #self.buttons, 1, -1 do
        local b = self.buttons[i]
        if inRect(x, y, b.x, b.y, b.w, b.h) then
            if b.action then b.action() end
            return true
        end
    end
    if self.menuOpen and not inRect(x, y, self.menuX, self.menuY, MENU_W, 8 * MENU_ITEM_H + 10) then
        self.menuOpen = false
    end
    return false
end

return UI
