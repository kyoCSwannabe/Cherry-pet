-- Minimal English & Spanish string tables for Cherry
local i18n = {}

i18n.strings = {
    en = {
        app_name = "Cherry",

        -- Context menu
        menu_feed = "Feed",
        menu_ball = "Toss Toy",
        menu_shop = "Shop",
        menu_closet = "Closet",
        menu_stats = "Stats",
        menu_settings = "Settings",
        menu_pause = "Pause Tracking",
        menu_resume = "Resume Tracking",
        menu_hide = "Hide Cherry",
        menu_show = "Show Cherry",
        menu_quit = "Quit",

        -- Panel titles & tabs
        panel_shop = "Cherry Shop",
        panel_closet = "Closet",
        panel_stats = "Cherry Stats",
        panel_settings = "Settings",
        tab_foods = "Food",
        tab_hats = "Hats",
        tab_toys = "Toys",
        close = "X",

        -- Hats
        item_cherry_bow = "Cherry Bow",
        item_cherry_bow_desc = "Glossy twin-cherry ribbon bow.",
        item_cat_ears = "Cat Ears",
        item_cat_ears_desc = "Helmet clip-on biker cat ears.",
        item_sprout_hat = "Sprout Hat",
        item_sprout_hat_desc = "Cute leafy sprout on her helmet.",
        item_mini_crown = "Gold Crown",
        item_mini_crown_desc = "Tiny racer champion crown.",

        -- Foods
        item_berry = "Sweet Berry",
        item_berry_desc = "Light snack for hunger & mood.",
        item_boba_tea = "Iced Boba",
        item_boba_tea_desc = "Refreshing energy & mood boost.",
        item_cherry_pie = "Cherry Pie",
        item_cherry_pie_desc = "Cherry's favorite warm slice!",
        item_ramen = "Hot Ramen",
        item_ramen_desc = "Hearty pit-stop meal.",

        -- Toys
        item_ball = "Bouncy Ball",
        item_ball_desc = "Classic toy Cherry loves to chase.",
        item_mini_tire = "Mini Tire",
        item_mini_tire_desc = "High-bounce racer rubber tire.",
        item_paper_star = "Turbo Star",
        item_paper_star_desc = "Lucky mint-and-gold racing star.",

        -- Shop & Closet actions
        coins_label = "Coins",
        owned = "Owned",
        buy = "Buy",
        equip = "Equip",
        unequip = "Unequip",
        equipped = "Equipped",
        locked = "Locked",
        not_enough_coins = "Not enough coins!",
        no_food = "No food in bag!",
        in_bag = "In bag",
        drop = "Drop",
        use = "Toss",
        closet_empty = "Buy hats in the Shop to wear them here.",
        none = "None",

        -- Stats
        level_label = "Level",
        xp_label = "XP",
        hunger_label = "Hunger",
        mood_label = "Mood",
        energy_label = "Energy",
        mult_label = "Reward Mult",
        keys_label = "Key Events",
        clicks_label = "Mouse Clicks",
        combo_label = "Combo",
        tracking_on = "Tracking: ON",
        tracking_off = "Tracking: PAUSED",

        -- Settings
        language_label = "Language",
        lang_en = "English",
        lang_es = "Español",
        privacy_note = "Privacy: only event counts are tracked. Key codes are never read or saved.",
        reset_save = "Reset Save",
        reset_confirm = "Confirm Reset?",
        cancel = "Cancel",
        save_now = "Save Now",
        saved_toast = "Saved!",
        reset_toast = "Save reset",
    },

    es = {
        app_name = "Cherry",

        -- Menú contextual
        menu_feed = "Alimentar",
        menu_ball = "Lanzar Juguete",
        menu_shop = "Tienda",
        menu_closet = "Armario",
        menu_stats = "Estado",
        menu_settings = "Ajustes",
        menu_pause = "Pausar Rastreo",
        menu_resume = "Reanudar Rastreo",
        menu_hide = "Ocultar a Cherry",
        menu_show = "Mostrar a Cherry",
        menu_quit = "Salir",

        -- Títulos de paneles y pestañas
        panel_shop = "Tienda Cherry",
        panel_closet = "Armario",
        panel_stats = "Estado de Cherry",
        panel_settings = "Ajustes",
        tab_foods = "Comida",
        tab_hats = "Gorros",
        tab_toys = "Juguetes",
        close = "X",

        -- Gorros
        item_cherry_bow = "Lazo Cereza",
        item_cherry_bow_desc = "Lazo brillante con cerezas gemelas.",
        item_cat_ears = "Orejas de Gato",
        item_cat_ears_desc = "Orejas para el casco biker.",
        item_sprout_hat = "Brote Verde",
        item_sprout_hat_desc = "Un brote lindo en su casco.",
        item_mini_crown = "Corona Dorada",
        item_mini_crown_desc = "Corona de campeona de carreras.",

        -- Comida
        item_berry = "Baya Dulce",
        item_berry_desc = "Merienda ligera de hambre y ánimo.",
        item_boba_tea = "Té Boba",
        item_boba_tea_desc = "Bebida fría que da mucha energía.",
        item_cherry_pie = "Tarta Cereza",
        item_cherry_pie_desc = "¡El postre favorito de Cherry!",
        item_ramen = "Ramen Caliente",
        item_ramen_desc = "Comida completa de boxes.",

        -- Juguetes
        item_ball = "Pelota Saltarina",
        item_ball_desc = "Clásica pelota para perseguir.",
        item_mini_tire = "Llanta Mini",
        item_mini_tire_desc = "Llanta de carreras muy saltarina.",
        item_paper_star = "Estrella Turbo",
        item_paper_star_desc = "Estrella de la suerte menta y oro.",

        -- Tienda y Armario
        coins_label = "Monedas",
        owned = "Obtenido",
        buy = "Comprar",
        equip = "Equipar",
        unequip = "Quitar",
        equipped = "Equipado",
        locked = "Bloqueado",
        not_enough_coins = "¡Faltan monedas!",
        no_food = "¡Sin comida!",
        in_bag = "En bolsa",
        drop = "Soltar",
        use = "Lanzar",
        closet_empty = "Compra gorros en la Tienda para usarlos.",
        none = "Ninguno",

        -- Estado
        level_label = "Nivel",
        xp_label = "XP",
        hunger_label = "Hambre",
        mood_label = "Ánimo",
        energy_label = "Energía",
        mult_label = "Mult. Premio",
        keys_label = "Teclas",
        clicks_label = "Clics",
        combo_label = "Combo",
        tracking_on = "Rastreo: ACTIVO",
        tracking_off = "Rastreo: PAUSADO",

        -- Ajustes
        language_label = "Idioma",
        lang_en = "English",
        lang_es = "Español",
        privacy_note = "Privacidad: solo se cuentan eventos. Nunca se leen ni guardan teclas.",
        reset_save = "Reiniciar Datos",
        reset_confirm = "¿Confirmar?",
        cancel = "Cancelar",
        save_now = "Guardar Ahora",
        saved_toast = "¡Guardado!",
        reset_toast = "Datos reiniciados",
    },
}

function i18n.get(lang, key)
    local tbl = i18n.strings[lang] or i18n.strings.en
    return tbl[key] or i18n.strings.en[key] or key
end

return i18n
