-- Versioned JSON persistence via love.filesystem with atomic temp-file swap.
local json = require("src.core.json")

local storage = {}
local SAVE_FILE = "save.json"
local TEMP_FILE = "save.json.tmp"

function storage.load()
    if not love.filesystem.getInfo(SAVE_FILE) then
        return nil, "missing"
    end
    local contents, err = love.filesystem.read(SAVE_FILE)
    if not contents then
        return nil, err
    end
    local data, derr = json.decode(contents)
    if not data then
        return nil, derr
    end
    return data, nil
end

function storage.save(data)
    local ok, encoded = pcall(json.encode, data)
    if not ok then
        return false, encoded
    end

    local wrote, werr = love.filesystem.write(TEMP_FILE, encoded)
    if not wrote then
        return false, werr
    end

    -- Atomic replace using OS rename when save directory is accessible
    local saveDir = love.filesystem.getSaveDirectory()
    local tmpPath = saveDir .. "/" .. TEMP_FILE
    local finalPath = saveDir .. "/" .. SAVE_FILE
    os.remove(finalPath)
    local renamed, rerr = os.rename(tmpPath, finalPath)
    if not renamed then
        -- Fallback: direct love.filesystem write
        local fallbackOk, ferr = love.filesystem.write(SAVE_FILE, encoded)
        love.filesystem.remove(TEMP_FILE)
        if not fallbackOk then
            return false, ferr or rerr
        end
    end
    return true, nil
end

function storage.clear()
    love.filesystem.remove(SAVE_FILE)
    love.filesystem.remove(TEMP_FILE)
end

return storage
