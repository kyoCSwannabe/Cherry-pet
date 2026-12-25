-- No-op platform adapter for headless tests or non-Windows platforms.
local Noop = {}
Noop.__index = Noop

function Noop.new()
    return setmetatable({
        bounds = { x = 0, y = 0, w = 1280, h = 720 },
        workArea = { x = 0, y = 0, w = 1280, h = 680 },
        isOverlay = false,
        mode = "noop",
    }, Noop)
end

function Noop:init(_title, _lang)
    return true
end

function Noop:getBounds()
    return self.bounds, self.workArea
end

function Noop:getCursorPos()
    if love and love.mouse then
        return love.mouse.getPosition()
    end
    return -1, -1
end

function Noop:setClickThrough(_enabled) end
function Noop:setOverlayVisible(_visible) end
function Noop:setMenuLabels(_labels) end
function Noop:setTrayState(_visible, _paused) end

function Noop:poll(_dt)
    return {
        keyCount = 0,
        clickCount = 0,
        commands = {},
        ledges = nil,
        fullscreenActive = false,
    }
end

function Noop:shutdown() end

return Noop
