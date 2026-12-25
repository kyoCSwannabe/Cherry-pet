-- LÖVE 11.5 configuration for Cherry desktop overlay
function love.conf(t)
    t.identity = "CherryPet"
    t.version = "11.5"
    t.console = false

    t.window.title = "Cherry"
    -- Start tiny so there is no large black flash before win32_overlay configures the overlay
    t.window.width = 1
    t.window.height = 1
    t.window.borderless = true
    t.window.resizable = false
    t.window.vsync = 1
    t.window.msaa = 0
    t.window.highdpi = false
    t.window.usedpiscale = false
    t.window.x = 0
    t.window.y = 0

    -- Disable unused modules for a lean desktop overlay
    t.modules.audio = false
    t.modules.sound = false
    t.modules.joystick = false
    t.modules.physics = false
    t.modules.video = false
    t.modules.touch = false
    t.modules.thread = false
end
