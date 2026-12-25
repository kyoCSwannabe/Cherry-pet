-- Renders Cherry (48x48 animated biker sprite), layered hats, cherry combo glow, props, and particles.
local items = require("src.core.items")

local renderer = {}

local function pickCherrySprite(sim, spr)
    local c = spr.cherry or spr.slime
    local p = sim.state.pet
    if p.state == "drag" then
        return c.drag
    elseif p.state == "sleep" then
        return c.sleep
    elseif sim.tapAnimTimer > 0 then
        return c.tap or c.happy
    elseif p.state == "eat" then
        return c.eat or c.happy
    elseif p.state == "pet" then
        return c.happy
    elseif sim:isGrumpy() then
        return c.grumpy
    elseif p.state == "walk" and p.grounded then
        if math.floor(sim.hopPhase / math.pi) % 2 == 0 then
            return c.walk_1 or c.idle
        else
            return c.walk_2 or c.idle
        end
    elseif sim.isBlinking then
        return c.blink
    elseif math.floor(sim.time * 1.4) % 2 == 1 then
        return c.idle_2 or c.idle
    end
    return c.idle
end

local function drawStar(x, y, s, alpha)
    love.graphics.setColor(1.00, 0.88, 0.34, alpha)
    local verts = {}
    for i = 0, 9 do
        local angle = -math.pi * 0.5 + i * (math.pi / 5)
        local r = (i % 2 == 0) and (s * 1.15) or (s * 0.48)
        verts[#verts + 1] = x + math.cos(angle) * r
        verts[#verts + 1] = y + math.sin(angle) * r
    end
    love.graphics.polygon("fill", verts)
end

function renderer.draw(sim, spr, font, colorkey)
    local p = sim.state.pet
    local spec = items.species.cherry
    local scale = spec.scale

    -- Ground shadow (deep cherry-plum oval in colorkey mode to avoid magenta fringing)
    if p.grounded then
        if colorkey then
            love.graphics.setColor(0.14, 0.08, 0.12, 1)
        else
            love.graphics.setColor(0.14, 0.04, 0.10, 0.28)
        end
        love.graphics.ellipse("fill", p.x, p.y - 1, 28 * sim.squashX, 5)
    end

    -- Live Cherry-themed combo glow behind Cherry when typing/clicking
    if sim.glowIntensity > 0.05 then
        local g = sim.glowIntensity
        local pulse = 1 + math.sin(sim.time * 16) * 0.06
        if colorkey then
            love.graphics.setLineWidth(3)
            love.graphics.setColor(0.90, 0.36, 0.58, 1)
            love.graphics.circle("line", p.x, p.y - 52, (48 + 14 * g) * pulse)
            love.graphics.setLineWidth(2)
            love.graphics.setColor(0.70, 0.89, 0.86, 1)
            love.graphics.circle("line", p.x, p.y - 52, (40 + 10 * g) * pulse)
            love.graphics.setLineWidth(1)
        else
            love.graphics.setColor(0.90, 0.33, 0.55, 0.24 * g)
            love.graphics.circle("fill", p.x, p.y - 52, 62 * pulse)
            love.graphics.setColor(0.71, 0.89, 0.87, 0.20 * g)
            love.graphics.circle("fill", p.x, p.y - 52, 46 * pulse)
        end
    end

    -- Dropped foods
    for _, f in ipairs(sim.foods) do
        local fImg = spr.foods[f.itemId]
        if fImg then
            if f.grounded then
                love.graphics.setColor(0.14, 0.08, 0.12, colorkey and 1 or 0.24)
                love.graphics.ellipse("fill", f.x, f.y + f.radius - 1, 12, 3.5)
            end
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(fImg, f.x, f.y, 0, 2.2, 2.2, 8, 8)
        end
    end

    -- Active bouncy toy
    if sim.ball then
        local b = sim.ball
        local bImg = spr.toys[b.itemId or "ball"] or spr.toys.ball
        if bImg then
            if b.grounded then
                love.graphics.setColor(0.14, 0.08, 0.12, colorkey and 1 or 0.24)
                love.graphics.ellipse("fill", b.x, b.y + b.radius - 1, 14, 4)
            end
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(bImg, b.x, b.y, b.rot, 2.3, 2.3, 8, 8)
        end
    end

    -- Bobbing / hop animation
    local bobY = 0
    if p.state == "walk" and p.grounded then
        bobY = -math.abs(math.sin(sim.hopPhase)) * 7
    elseif p.state == "sleep" and p.grounded then
        bobY = math.sin(sim.time * 2.1) * 1.5
    elseif sim.tapAnimTimer > 0 and p.grounded then
        bobY = -math.sin((sim.tapAnimTimer / 0.22) * math.pi) * 10
    end

    local drawX = math.floor(p.x + 0.5)
    local drawY = math.floor(p.y + bobY + 0.5)
    local sx = sim.squashX * scale * p.facing
    local sy = sim.squashY * scale

    -- Draw Cherry anchored at her boots bottom-center (24, 42)
    local cherryImg = pickCherrySprite(sim, spr)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(cherryImg, drawX, drawY, 0, sx, sy, spec.originX, spec.originY)

    -- Draw equipped hat anchored cleanly on top of Cherry's helmet
    local hatId = sim.state.inventory.equippedHat
    if hatId and spr.hats[hatId] then
        local hatDef = items.findHat(hatId)
        local hatImg = spr.hats[hatId]
        local hatOffY = (hatDef and hatDef.offsetY) or 0
        local anchorOffsetY = (spec.hatAnchorY + hatOffY - spec.originY) * sy
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(hatImg, drawX, drawY + anchorOffsetY, 0, sx, sy, 8, 14)
    end

    -- Sleep Zzz indicator
    if p.state == "sleep" then
        local zOff = (sim.time * 18) % 24
        love.graphics.setFont(font)
        if colorkey then
            love.graphics.setColor(0.16, 0.08, 0.14, 1)
            love.graphics.rectangle("fill", drawX + 26, drawY - 108 - zOff * 0.8, 28, 24, 4, 4)
            love.graphics.setColor(1.0, 0.78, 0.86, 1)
            love.graphics.print("zZ", drawX + 32, drawY - 104 - zOff * 0.8)
        else
            love.graphics.setColor(1.0, 0.78, 0.86, 1 - zOff / 24)
            love.graphics.print("z", drawX + 30, drawY - 94 - zOff)
            love.graphics.print("Z", drawX + 40, drawY - 106 - zOff * 0.7)
        end
    end

    -- Live combo counter badge when actively typing/clicking
    if sim.combo >= 3 and sim.comboTimer > 0 then
        local alpha = colorkey and 1 or math.min(1, sim.comboTimer / 0.5)
        local badgeText = "x" .. tostring(sim.combo)
        love.graphics.setFont(font)
        local tw = font:getWidth(badgeText)
        local bx = drawX - tw * 0.5 - 8
        local by = drawY - 134
        love.graphics.setColor(0.16, 0.08, 0.14, colorkey and 1 or 0.88 * alpha)
        love.graphics.rectangle("fill", bx, by, tw + 16, 20, 6, 6)
        love.graphics.setColor(1, 0.76, 0.88, alpha)
        love.graphics.print(badgeText, bx + 8, by + 3)
    end

    -- Paused tracking subtle badge dot
    if sim.state.settings.trackingPaused then
        love.graphics.setFont(font)
        local pTxt = "||"
        local bx = drawX + 30
        local by = drawY - 114
        love.graphics.setColor(0.18, 0.09, 0.15, 1)
        love.graphics.rectangle("fill", bx, by, 20, 18, 4, 4)
        love.graphics.setColor(1, 0.75, 0.3, 1)
        love.graphics.print(pTxt, bx + 5, by + 2)
    end

    -- Particles
    love.graphics.setFont(font)
    for _, pt in ipairs(sim.particles) do
        local alpha = colorkey and 1 or math.max(0, 1 - pt.life / pt.maxLife)
        if pt.kind == "heart" or pt.kind == "star" then
            drawStar(pt.x, pt.y, 7, alpha)
        elseif pt.kind == "sparkle" then
            love.graphics.setColor(0.75, 0.96, 0.92, alpha)
            love.graphics.rectangle("fill", pt.x - 2, pt.y - 5, 4, 10)
            love.graphics.rectangle("fill", pt.x - 5, pt.y - 2, 10, 4)
        elseif pt.kind == "text" and pt.text then
            local c = pt.color or { 1, 0.84, 0.90, 1 }
            if colorkey then
                local tw = font:getWidth(pt.text)
                love.graphics.setColor(0.15, 0.08, 0.13, 1)
                love.graphics.rectangle("fill", pt.x - 4, pt.y - 1, tw + 8, font:getHeight() + 2, 3, 3)
            else
                love.graphics.setColor(0.12, 0.04, 0.10, 0.75 * alpha)
                love.graphics.print(pt.text, pt.x + 1, pt.y + 1)
            end
            love.graphics.setColor(c[1], c[2], c[3], alpha)
            love.graphics.print(pt.text, pt.x, pt.y)
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return renderer
