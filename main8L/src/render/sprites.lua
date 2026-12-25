-- Procedural crisp pixel-art sprites for Cherry (Biker) - 48x48 High-Resolution Grid
-- plus expanded Cherry-themed hats, foods, and toys.
-- Any PNG placed at `assets/sprites/<name>.png` automatically overrides the built-in sprite.

local sprites = {}

local function newPixelImage(w, h, palette, rows)
    local data = love.image.newImageData(w, h)
    for y = 1, h do
        local row = rows[y]
        if row then
            for x = 1, w do
                local ch = row:sub(x, x)
                local col = palette[ch]
                if col then
                    data:setPixel(x - 1, y - 1, col[1], col[2], col[3], col[4] or 1)
                end
            end
        end
    end
    local img = love.graphics.newImage(data)
    img:setFilter("nearest", "nearest")
    return img
end

local function tryLoadOverride(filename)
    local path = "assets/sprites/" .. filename
    if love.filesystem.getInfo(path) then
        local img = love.graphics.newImage(path)
        img:setFilter("nearest", "nearest")
        return img
    end
    return nil
end

-- Version 3 Palette: Sampled directly from the high-res 48x48 Cherry sprite
local CHERRY_V3_PAL = {
    ["."] = nil,
    ["a"] = { 0.965, 0.965, 0.965, 1 }, -- bright white highlight
    ["b"] = { 0.961, 0.953, 0.906, 1 }, -- cream white
    ["c"] = { 0.992, 0.925, 0.843, 1 }, -- light peach skin
    ["d"] = { 0.933, 0.937, 0.933, 1 }, -- soft white
    ["e"] = { 0.706, 0.886, 0.867, 1 }, -- mint visor highlight
    ["f"] = { 0.890, 0.792, 0.694, 1 }, -- warm beige
    ["g"] = { 0.690, 0.820, 0.796, 1 }, -- mint visor shade
    ["h"] = { 0.894, 0.710, 0.557, 1 }, -- skin base
    ["i"] = { 0.906, 0.545, 0.584, 1 }, -- soft cherry rose / blush
    ["j"] = { 0.847, 0.333, 0.549, 1 }, -- cherry pink
    ["k"] = { 0.788, 0.255, 0.498, 1 }, -- deep cherry pink
    ["l"] = { 0.184, 0.161, 0.180, 1 }, -- dark charcoal
    ["m"] = { 0.141, 0.141, 0.157, 1 }, -- outline dark
    ["n"] = { 0.137, 0.141, 0.153, 1 }, -- outline dark alt
    ["o"] = { 0.133, 0.133, 0.153, 1 }, -- deepest outline
    ["s"] = { 1.000, 0.930, 0.450, 1 }, -- sparkle yellow
}

local function baseCherryRows()
    return {
        "................................................",
        "................................................",
        "................................................",
        "................................................",
        "................................................",
        "................................................",
        "......................ommm......................",
        ".....................maddam.....................",
        "......................mhhm......................",
        ".....................maddam.....................",
        "......................mmaohm....................",
        "........................mhm.....................",
        "....................mmmommmm....................",
        "..................mokkkkkkkkmm..................",
        ".................mkiikkkkkkkjkm.................",
        "................mkikkkkkkkkkkkko................",
        "...............mkikkkkkkkkkkkkkkn...............",
        "..............mkkjkeeeeeeeeeejjkkm..............",
        "..............mkkeemomommoommeejjm..............",
        ".............ojkegmdddaaaadadmgekjo.............",
        ".............mkjgmdaaadaddaaadmgkko.............",
        ".............mjemdadaddaadaadadmejo.............",
        ".............mkeoadddhdaddhddaaoekm.............",
        ".............mkgodanmoddadommdamgko.............",
        ".............okgoamhmhhddhhnhnamgkm.............",
        "..............ogoaahmhhhhhhmhaamgo..............",
        "..............mkgmahohhhhhhnhaogkm..............",
        "...............ogmahhhhkkhhhhdmgm...............",
        "...............mmoahhhhkhhhhhaono...............",
        "...............mdddnhhhhhhhhoaddm...............",
        "..............mddaddmmfhhfmmddaddm..............",
        "..............madddohjfhhfjhmdddam..............",
        ".............oadddadjiiiiiijdadddao.............",
        ".............odddoaaoaaaaaaoadoddao.............",
        ".............oadoiidajiiiijddiiodao.............",
        "..............mdmhhodcaaaacamhhmdm..............",
        "...............mdmodojiiiijodmodm...............",
        "................mddmllllmlllmddm................",
        ".................ommlllonlllmno.................",
        "...................ohho..ohhm...................",
        "...................oaio..oiao...................",
        "....................mm....mo....................",
        "................................................",
        "................................................",
        "................................................",
        "................................................",
        "................................................",
        "................................................",
    }
end

local function put(rows, r, c, ch)
    local s = rows[r]
    rows[r] = s:sub(1, c - 1) .. ch .. s:sub(c + 1)
end

local function shiftRow(rows, r, dx)
    local s = rows[r]
    local w = #s
    if dx > 0 then
        rows[r] = string.rep(".", dx) .. s:sub(1, w - dx)
    elseif dx < 0 then
        local d = -dx
        rows[r] = s:sub(d + 1) .. string.rep(".", d)
    end
end

local function clearEyes(rows)
    -- Clean eye region back to soft skin/hair tones before painting an expression
    for c = 19, 22 do
        put(rows, 24, c, "h")
        put(rows, 25, c, "h")
        put(rows, 26, c, "h")
    end
    for c = 27, 30 do
        put(rows, 24, c, "h")
        put(rows, 25, c, "h")
        put(rows, 26, c, "h")
    end
    -- Keep upper hairline soft
    put(rows, 24, 19, "a"); put(rows, 24, 22, "d")
    put(rows, 24, 27, "d"); put(rows, 24, 30, "a")
end

local function addBlush(rows)
    put(rows, 26, 19, "i"); put(rows, 26, 20, "i")
    put(rows, 26, 29, "i"); put(rows, 26, 30, "i")
end

local function setHappyEyes(rows)
    clearEyes(rows)
    -- ^ ^ smiling eyes
    put(rows, 25, 19, "o"); put(rows, 24, 20, "o"); put(rows, 25, 21, "o")
    put(rows, 25, 28, "o"); put(rows, 24, 29, "o"); put(rows, 25, 30, "o")
    addBlush(rows)
end

local function setLegsWalk1(rows)
    -- Left foot forward/up slightly, right foot planted back
    rows[39] = "................ommlllonlllmno.................."
    rows[40] = ".................ohho...ohhm...................."
    rows[41] = ".................oaio...oiao...................."
    rows[42] = "..................mm.....mo....................."
    rows[43] = "................................................"
end

local function setLegsWalk2(rows)
    -- Right foot forward/up slightly, left foot planted back
    rows[39] = "..................ommlllonlllmno................"
    rows[40] = "....................ohho...ohhm................."
    rows[41] = "....................oaio...oiao................."
    rows[42] = ".....................mm.....mo.................."
    rows[43] = "................................................"
end

local function makeCherryV3Grid(expr)
    local rows = baseCherryRows()

    if expr == "idle_2" then
        -- Subtle breathing/visor gleam shift + tuft sway
        shiftRow(rows, 7, 1)
        shiftRow(rows, 8, 1)
        put(rows, 18, 22, "a"); put(rows, 18, 23, "a")
        put(rows, 18, 27, "g")
    elseif expr == "blink" then
        clearEyes(rows)
        for c = 19, 21 do put(rows, 25, c, "o") end
        for c = 28, 30 do put(rows, 25, c, "o") end
        addBlush(rows)
    elseif expr == "happy" then
        -- Keep Cherry's face identical to idle (tiny cheerful tuft perk only)
        shiftRow(rows, 7, -1)
    elseif expr == "tap" then
        setHappyEyes(rows)
        -- Excited spark glint on visor & tuft perk
        shiftRow(rows, 7, -1)
        put(rows, 18, 20, "a"); put(rows, 18, 21, "a"); put(rows, 18, 25, "a")
        put(rows, 28, 23, "k"); put(rows, 28, 24, "a"); put(rows, 28, 25, "a"); put(rows, 28, 26, "k")
        put(rows, 29, 24, "k"); put(rows, 29, 25, "k")
        -- Tiny twinkle near antenna
        put(rows, 9, 29, "s"); put(rows, 10, 28, "s"); put(rows, 10, 30, "s"); put(rows, 11, 29, "s")
    elseif expr == "eat" then
        setHappyEyes(rows)
        -- Cute chewing cheek & small round bite mouth
        put(rows, 26, 21, "i"); put(rows, 26, 28, "i")
        put(rows, 28, 24, "k"); put(rows, 28, 25, "k")
        put(rows, 29, 24, "i"); put(rows, 29, 25, "k")
    elseif expr == "sleep" then
        clearEyes(rows)
        -- Gentle closed U eyes
        put(rows, 25, 19, "o"); put(rows, 26, 20, "o"); put(rows, 25, 21, "o")
        put(rows, 25, 28, "o"); put(rows, 26, 29, "o"); put(rows, 25, 30, "o")
        -- Small peaceful 'o' mouth
        put(rows, 28, 24, "h"); put(rows, 28, 25, "i")
        put(rows, 29, 24, "h")
        -- Relaxed tuft droop
        shiftRow(rows, 7, 1)
        shiftRow(rows, 8, 1)
    elseif expr == "grumpy" then
        clearEyes(rows)
        -- Angled brows + intense half-lidded eyes
        put(rows, 24, 19, "o"); put(rows, 24, 20, "o"); put(rows, 25, 21, "o")
        put(rows, 24, 30, "o"); put(rows, 24, 29, "o"); put(rows, 25, 28, "o")
        put(rows, 25, 20, "m"); put(rows, 26, 20, "m")
        put(rows, 25, 29, "m"); put(rows, 26, 29, "m")
        -- Pouty frown
        put(rows, 28, 24, "h"); put(rows, 28, 25, "h")
        put(rows, 29, 23, "o"); put(rows, 28, 24, "o"); put(rows, 28, 25, "o"); put(rows, 29, 26, "o")
    elseif expr == "drag" then
        -- Keep Cherry's face identical to idle; only dangle/kick the boots
        rows[40] = "..................ohho....ohhm.................."
        rows[41] = ".................oaio......oiao................."
        rows[42] = "..................mm........mo.................."
    elseif expr == "walk_1" then
        shiftRow(rows, 7, -1)
        put(rows, 18, 21, "a")
        setLegsWalk1(rows)
    elseif expr == "walk_2" then
        shiftRow(rows, 7, 1)
        put(rows, 18, 26, "a")
        setLegsWalk2(rows)
    end

    return newPixelImage(48, 48, CHERRY_V3_PAL, rows)
end

-- === HATS ===

local HAT_PAL = {
    ["."] = nil,
    ["o"] = { 0.11, 0.25, 0.12, 1 },
    ["l"] = { 0.36, 0.85, 0.30, 1 },
    ["h"] = { 0.65, 0.98, 0.45, 1 },
    ["s"] = { 0.45, 0.30, 0.14, 1 },
}

local function makeSproutHat()
    local rows = {
        "................",
        "................",
        "................",
        "..ooo......ooo..",
        ".ohhlo....olhho.",
        ".olhhlo..olhhlo.",
        "..ollllooolllo..",
        "...ooollllooo...",
        "......oooo......",
        ".......os.......",
        ".......os.......",
        ".......os.......",
        "......ooso......",
        ".....oossso.....",
        "......oooo......",
        "................",
    }
    return newPixelImage(16, 16, HAT_PAL, rows)
end

local BOW_PAL = {
    ["."] = nil,
    ["o"] = { 0.22, 0.06, 0.14, 1 },
    ["p"] = { 0.92, 0.32, 0.56, 1 },
    ["d"] = { 0.72, 0.18, 0.42, 1 },
    ["h"] = { 1.00, 0.68, 0.80, 1 },
    ["r"] = { 0.96, 0.20, 0.36, 1 },
    ["w"] = { 1.00, 0.92, 0.95, 1 },
    ["g"] = { 0.34, 0.82, 0.46, 1 },
}

local function makeCherryBow()
    local rows = {
        "................",
        "................",
        "................",
        "................",
        "..oooo....oooo..",
        ".ohpppo..opppho.",
        ".opppppoohppppo.",
        ".opdpdpoopdpdpo.",
        "..ooooggggoooo..",
        ".....oggdgo.....",
        "....ooorrooo....",
        "...orwroorwro...",
        "...orrroorrro...",
        "....ooo..ooo....",
        "................",
        "................",
    }
    return newPixelImage(16, 16, BOW_PAL, rows)
end

local EARS_PAL = {
    ["."] = nil,
    ["o"] = { 0.14, 0.12, 0.16, 1 },
    ["d"] = { 0.78, 0.25, 0.50, 1 },
    ["p"] = { 0.98, 0.60, 0.74, 1 },
    ["w"] = { 1.00, 0.88, 0.92, 1 },
}

local function makeCatEars()
    local rows = {
        "................",
        "................",
        "................",
        "................",
        "................",
        "..oo........oo..",
        ".oddo......oddo.",
        ".odpdo....odpdo.",
        "odppwdo..odwppdo",
        "odpppooddoopppdo",
        "odddoooooooooodo",
        ".ooo........ooo.",
        "................",
        "................",
        "................",
        "................",
    }
    return newPixelImage(16, 16, EARS_PAL, rows)
end

local CROWN_PAL = {
    ["."] = nil,
    ["o"] = { 0.30, 0.18, 0.04, 1 },
    ["y"] = { 1.00, 0.84, 0.22, 1 },
    ["h"] = { 1.00, 0.96, 0.62, 1 },
    ["d"] = { 0.86, 0.58, 0.10, 1 },
    ["r"] = { 0.94, 0.26, 0.48, 1 },
    ["m"] = { 0.62, 0.92, 0.88, 1 },
}

local function makeMiniCrown()
    local rows = {
        "................",
        "................",
        "................",
        "................",
        ".......oo.......",
        "..oo..ohho..oo..",
        ".ohyo.oyyo.oyho.",
        ".oyyoooyyoooyyo.",
        ".oyyyymyyryyyyo.",
        ".oddyyyyyyyyddo.",
        ".oddddddddddddo.",
        "..oooooooooooo..",
        "................",
        "................",
        "................",
        "................",
    }
    return newPixelImage(16, 16, CROWN_PAL, rows)
end

-- === FOODS ===

local BERRY_PAL = {
    ["."] = nil,
    ["o"] = { 0.24, 0.06, 0.12, 1 },
    ["r"] = { 0.94, 0.24, 0.38, 1 },
    ["d"] = { 0.72, 0.12, 0.26, 1 },
    ["w"] = { 1.00, 0.82, 0.86, 1 },
    ["g"] = { 0.28, 0.80, 0.36, 1 },
    ["l"] = { 0.12, 0.34, 0.16, 1 },
}

local function makeBerry()
    local rows = {
        "................",
        "......lll.......",
        "....llgggl.ll...",
        "...lggggglgggl..",
        "....llgooolll...",
        "...oorrrwrrroo..",
        "..orrrwwrrrrrro.",
        "..orrrrrrrrrrro.",
        "..orrrrrrrrrrro.",
        "..orrrrrrrrrrdo.",
        "..odrrrrrrrrddo.",
        "...odrrrrrrddo..",
        "....oddddddoo...",
        "......ooooo.....",
        "................",
        "................",
    }
    return newPixelImage(16, 16, BERRY_PAL, rows)
end

local BOBA_PAL = {
    ["."] = nil,
    ["o"] = { 0.20, 0.12, 0.18, 1 },
    ["c"] = { 0.98, 0.86, 0.78, 1 },
    ["t"] = { 0.92, 0.62, 0.74, 1 },
    ["d"] = { 0.76, 0.42, 0.56, 1 },
    ["w"] = { 0.98, 0.98, 1.00, 1 },
    ["b"] = { 0.24, 0.14, 0.20, 1 },
    ["m"] = { 0.62, 0.90, 0.86, 1 },
}

local function makeBobaTea()
    local rows = {
        "........oo......",
        "........omo.....",
        ".......ommo.....",
        "....oooooooooo..",
        "...owwwwwwwwwwo.",
        "...oowwwwwwwwoo.",
        "....otttwtttto..",
        "....otttttttto..",
        "....otttwtttto..",
        "....otdddddtto..",
        "....odbdbdbdto..",
        "....oddbdbdddo..",
        ".....odbdbddo...",
        "......oooooo....",
        "................",
        "................",
    }
    return newPixelImage(16, 16, BOBA_PAL, rows)
end

local PIE_PAL = {
    ["."] = nil,
    ["o"] = { 0.24, 0.10, 0.10, 1 },
    ["k"] = { 0.92, 0.72, 0.44, 1 },
    ["d"] = { 0.74, 0.50, 0.26, 1 },
    ["r"] = { 0.92, 0.24, 0.42, 1 },
    ["h"] = { 1.00, 0.58, 0.68, 1 },
    ["w"] = { 1.00, 0.95, 0.92, 1 },
}

local function makeCherryPie()
    local rows = {
        "................",
        "................",
        ".......ooo......",
        ".....oowwwooo...",
        "....oowwwhhhro..",
        "...okkkkkrrrro..",
        "..okddkkkrrrrro.",
        "..okkkrrrhhrrro.",
        "..oddkrrrrrrrdo.",
        "..odddrrrrrrrdo.",
        "..okkkddddddkko.",
        "...okkkkkkkkkko.",
        "....oooooooooo..",
        "................",
        "................",
        "................",
    }
    return newPixelImage(16, 16, PIE_PAL, rows)
end

local RAMEN_PAL = {
    ["."] = nil,
    ["o"] = { 0.20, 0.10, 0.14, 1 },
    ["w"] = { 0.98, 0.98, 0.98, 1 },
    ["r"] = { 0.86, 0.28, 0.48, 1 },
    ["b"] = { 0.94, 0.68, 0.34, 1 },
    ["y"] = { 1.00, 0.88, 0.46, 1 },
    ["g"] = { 0.40, 0.84, 0.46, 1 },
    ["p"] = { 1.00, 0.62, 0.76, 1 },
}

local function makeRamen()
    local rows = {
        ".....w...w......",
        "....w...w...oo..",
        ".....w...wooo...",
        "..oooooooooo....",
        ".obbbbbbbgbooo..",
        ".obypyybyyybwo..",
        ".orrrrrrrrrrro..",
        "..orwrrrrrwro...",
        "..orrrrrrrrrro..",
        "...orrrrrrrro...",
        "....orrwwrro....",
        ".....oooooo.....",
        "......oooo......",
        "................",
        "................",
        "................",
    }
    return newPixelImage(16, 16, RAMEN_PAL, rows)
end

-- === TOYS ===

local BALL_PAL = {
    ["."] = nil,
    ["o"] = { 0.18, 0.10, 0.18, 1 },
    ["p"] = { 0.88, 0.32, 0.56, 1 },
    ["m"] = { 0.68, 0.89, 0.86, 1 },
    ["w"] = { 1.00, 1.00, 1.00, 1 },
    ["y"] = { 1.00, 0.88, 0.40, 1 },
}

local function makeBall()
    local rows = {
        "................",
        ".....oooooo.....",
        "...ooppwwmmoo...",
        "..oppwwmmmmmmmo.",
        "..opppmmmmmmmmo.",
        ".oppppmmmmmmmmo.",
        ".oppppmmmmmmmmo.",
        ".oyyyymmmmmyyyo.",
        ".oyyyyypppyyyyo.",
        ".oppppppppppppo.",
        "..oppppppppppo..",
        "..oppwwyyyyppo..",
        "...ooyyyyyyoo...",
        ".....oooooo.....",
        "................",
        "................",
    }
    return newPixelImage(16, 16, BALL_PAL, rows)
end

local TIRE_PAL = {
    ["."] = nil,
    ["o"] = { 0.12, 0.10, 0.14, 1 },
    ["t"] = { 0.24, 0.22, 0.26, 1 },
    ["g"] = { 0.42, 0.40, 0.46, 1 },
    ["p"] = { 0.88, 0.32, 0.56, 1 },
    ["w"] = { 0.96, 0.96, 0.98, 1 },
}

local function makeMiniTire()
    local rows = {
        "................",
        ".....oooooo.....",
        "...oottgtttoo...",
        "..ottggtttggto..",
        "..ottttoootttto.",
        ".otgtoowwwootgo.",
        ".otttooppwootto.",
        ".otttoopppootto.",
        ".otgtoowpwootgo.",
        ".ottttoowootttto",
        "..ottggtttggto..",
        "..oottgtttggoo..",
        "...oottggtttoo..",
        ".....oooooo.....",
        "................",
        "................",
    }
    return newPixelImage(16, 16, TIRE_PAL, rows)
end

local STAR_PAL = {
    ["."] = nil,
    ["o"] = { 0.22, 0.12, 0.16, 1 },
    ["y"] = { 1.00, 0.88, 0.32, 1 },
    ["h"] = { 1.00, 0.98, 0.72, 1 },
    ["m"] = { 0.68, 0.92, 0.88, 1 },
    ["p"] = { 0.92, 0.34, 0.58, 1 },
}

local function makePaperStar()
    local rows = {
        ".......oo.......",
        "......ohyo......",
        "......oyyo......",
        ".....ohyyyo.....",
        ".oooooymmyooooo.",
        "ohyyyymmmmyyyho.",
        ".oyyyymppmyyyo..",
        "..oyyymppmyyo...",
        "...oyymmmmyo....",
        "...oyyyyyyyo....",
        "..oyyyoooyyyo...",
        "..oyyo...oyyo...",
        ".oyyo.....oyyo..",
        "..oo.......oo...",
        "................",
        "................",
    }
    return newPixelImage(16, 16, STAR_PAL, rows)
end

function sprites.load()
    local cherry = {
        idle = tryLoadOverride("cherry_idle.png") or tryLoadOverride("slime_idle.png") or makeCherryV3Grid("idle"),
        idle_2 = tryLoadOverride("cherry_idle_2.png") or makeCherryV3Grid("idle_2"),
        walk_1 = tryLoadOverride("cherry_walk_1.png") or makeCherryV3Grid("walk_1"),
        walk_2 = tryLoadOverride("cherry_walk_2.png") or makeCherryV3Grid("walk_2"),
        blink = tryLoadOverride("cherry_blink.png") or tryLoadOverride("slime_blink.png") or makeCherryV3Grid("blink"),
        happy = tryLoadOverride("cherry_happy.png") or tryLoadOverride("slime_happy.png") or makeCherryV3Grid("happy"),
        tap = tryLoadOverride("cherry_tap.png") or makeCherryV3Grid("tap"),
        eat = tryLoadOverride("cherry_eat.png") or makeCherryV3Grid("eat"),
        sleep = tryLoadOverride("cherry_sleep.png") or tryLoadOverride("slime_sleep.png") or makeCherryV3Grid("sleep"),
        grumpy = tryLoadOverride("cherry_grumpy.png") or tryLoadOverride("slime_grumpy.png") or makeCherryV3Grid("grumpy"),
        drag = tryLoadOverride("cherry_drag.png") or tryLoadOverride("slime_drag.png") or makeCherryV3Grid("drag"),
    }

    return {
        cherry = cherry,
        slime = cherry, -- legacy alias
        hats = {
            sprout_hat = tryLoadOverride("sprout_hat.png") or makeSproutHat(),
            cherry_bow = tryLoadOverride("cherry_bow.png") or makeCherryBow(),
            cat_ears = tryLoadOverride("cat_ears.png") or makeCatEars(),
            mini_crown = tryLoadOverride("mini_crown.png") or makeMiniCrown(),
        },
        foods = {
            berry = tryLoadOverride("berry.png") or makeBerry(),
            boba_tea = tryLoadOverride("boba_tea.png") or makeBobaTea(),
            cherry_pie = tryLoadOverride("cherry_pie.png") or makeCherryPie(),
            ramen = tryLoadOverride("ramen.png") or makeRamen(),
        },
        toys = {
            ball = tryLoadOverride("ball.png") or makeBall(),
            mini_tire = tryLoadOverride("mini_tire.png") or makeMiniTire(),
            paper_star = tryLoadOverride("paper_star.png") or makePaperStar(),
        },
    }
end

return sprites
