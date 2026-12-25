-- Cherry (Biker) catalog: 1 species, 4 hats, 4 foods, 3 toys.
local items = {}

items.species = {
    cherry = {
        id = "cherry",
        width = 48,
        height = 48,
        scale = 3,
        -- Origin (feet bottom-center) in 48x48 sprite space
        originX = 24,
        originY = 42,
        -- Pixel anchor (in 48x48 sprite space) for hat bottom-center (top of helmet)
        hatAnchorX = 24,
        hatAnchorY = 12,
    },
}

-- Legacy alias for compatibility with older modules/tests
items.species.slime = items.species.cherry

items.hats = {
    {
        id = "cherry_bow",
        nameKey = "item_cherry_bow",
        descKey = "item_cherry_bow_desc",
        price = 30,
        slot = "hat",
        offsetY = 1,
    },
    {
        id = "cat_ears",
        nameKey = "item_cat_ears",
        descKey = "item_cat_ears_desc",
        price = 55,
        slot = "hat",
        offsetY = 4,
    },
    {
        id = "sprout_hat",
        nameKey = "item_sprout_hat",
        descKey = "item_sprout_hat_desc",
        price = 25,
        slot = "hat",
        offsetY = 2,
    },
    {
        id = "mini_crown",
        nameKey = "item_mini_crown",
        descKey = "item_mini_crown_desc",
        price = 85,
        slot = "hat",
        offsetY = 2,
    },
}

items.foods = {
    {
        id = "berry",
        nameKey = "item_berry",
        descKey = "item_berry_desc",
        price = 5,
        hungerRestore = 28,
        moodRestore = 10,
        energyRestore = 6,
    },
    {
        id = "boba_tea",
        nameKey = "item_boba_tea",
        descKey = "item_boba_tea_desc",
        price = 10,
        hungerRestore = 18,
        moodRestore = 22,
        energyRestore = 26,
    },
    {
        id = "cherry_pie",
        nameKey = "item_cherry_pie",
        descKey = "item_cherry_pie_desc",
        price = 12,
        hungerRestore = 48,
        moodRestore = 20,
        energyRestore = 10,
    },
    {
        id = "ramen",
        nameKey = "item_ramen",
        descKey = "item_ramen_desc",
        price = 18,
        hungerRestore = 68,
        moodRestore = 25,
        energyRestore = 24,
    },
}

items.toys = {
    {
        id = "ball",
        nameKey = "item_ball",
        descKey = "item_ball_desc",
        price = 15,
        moodRestore = 14,
        energyCost = 4,
        bounciness = 0.72,
    },
    {
        id = "mini_tire",
        nameKey = "item_mini_tire",
        descKey = "item_mini_tire_desc",
        price = 35,
        moodRestore = 20,
        energyCost = 5,
        bounciness = 0.84,
    },
    {
        id = "paper_star",
        nameKey = "item_paper_star",
        descKey = "item_paper_star_desc",
        price = 50,
        moodRestore = 26,
        energyCost = 3,
        bounciness = 0.78,
    },
}

function items.findHat(id)
    for _, h in ipairs(items.hats) do
        if h.id == id then return h end
    end
    return nil
end

function items.findFood(id)
    for _, f in ipairs(items.foods) do
        if f.id == id then return f end
    end
    return nil
end

function items.findToy(id)
    for _, t in ipairs(items.toys) do
        if t.id == id then return t end
    end
    return nil
end

return items
