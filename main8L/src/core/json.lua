-- Minimal self-contained JSON encoder/decoder (pure Lua)
local json = {}

local function escape_str(s)
    local replacements = {
        ['"'] = '\\"',
        ['\\'] = '\\\\',
        ['\b'] = '\\b',
        ['\f'] = '\\f',
        ['\n'] = '\\n',
        ['\r'] = '\\r',
        ['\t'] = '\\t',
    }
    return '"' .. s:gsub('[%z\1-\31\\"]', function(c)
        return replacements[c] or string.format('\\u%04x', c:byte())
    end) .. '"'
end

local function is_array(t)
    local max_i = 0
    local count = 0
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or math.floor(k) ~= k then
            return false, 0
        end
        if k > max_i then max_i = k end
        count = count + 1
    end
    if max_i ~= count then
        return false, 0
    end
    return true, max_i
end

local function encode_value(val, seen)
    local vt = type(val)
    if val == nil then
        return "null"
    elseif vt == "boolean" then
        return val and "true" or "false"
    elseif vt == "number" then
        if val ~= val or val == math.huge or val == -math.huge then
            error("Cannot encode non-finite number")
        end
        if math.floor(val) == val and math.abs(val) < 1e15 then
            return string.format("%d", val)
        end
        return string.format("%.10g", val)
    elseif vt == "string" then
        return escape_str(val)
    elseif vt == "table" then
        if seen[val] then
            error("Cannot encode circular table")
        end
        seen[val] = true
        local arr, len = is_array(val)
        local parts = {}
        if arr and len > 0 then
            for i = 1, len do
                parts[i] = encode_value(val[i], seen)
            end
            seen[val] = nil
            return "[" .. table.concat(parts, ",") .. "]"
        else
            local keys = {}
            for k in pairs(val) do
                if type(k) == "string" then
                    keys[#keys + 1] = k
                end
            end
            table.sort(keys)
            for i, k in ipairs(keys) do
                parts[i] = escape_str(k) .. ":" .. encode_value(val[k], seen)
            end
            seen[val] = nil
            return "{" .. table.concat(parts, ",") .. "}"
        end
    else
        error("Unsupported JSON type: " .. vt)
    end
end

function json.encode(val)
    return encode_value(val, {})
end

function json.decode(str)
    if type(str) ~= "string" then
        return nil, "expected string"
    end
    local pos = 1
    local len = #str

    local function skip_ws()
        while pos <= len do
            local b = str:byte(pos)
            if b == 32 or b == 9 or b == 10 or b == 13 then
                pos = pos + 1
            else
                break
            end
        end
    end

    local parse_value

    local function parse_string()
        pos = pos + 1 -- skip opening quote
        local buf = {}
        while pos <= len do
            local c = str:sub(pos, pos)
            if c == '"' then
                pos = pos + 1
                return table.concat(buf)
            elseif c == '\\' then
                pos = pos + 1
                local esc = str:sub(pos, pos)
                if esc == '"' or esc == '\\' or esc == '/' then
                    buf[#buf + 1] = esc
                elseif esc == 'b' then
                    buf[#buf + 1] = '\b'
                elseif esc == 'f' then
                    buf[#buf + 1] = '\f'
                elseif esc == 'n' then
                    buf[#buf + 1] = '\n'
                elseif esc == 'r' then
                    buf[#buf + 1] = '\r'
                elseif esc == 't' then
                    buf[#buf + 1] = '\t'
                elseif esc == 'u' then
                    local hex = str:sub(pos + 1, pos + 4)
                    local code = tonumber(hex, 16)
                    if not code then error("invalid unicode escape at " .. pos) end
                    pos = pos + 4
                    if code < 0x80 then
                        buf[#buf + 1] = string.char(code)
                    elseif code < 0x800 then
                        buf[#buf + 1] = string.char(
                            0xC0 + math.floor(code / 0x40),
                            0x80 + (code % 0x40)
                        )
                    else
                        buf[#buf + 1] = string.char(
                            0xE0 + math.floor(code / 0x1000),
                            0x80 + (math.floor(code / 0x40) % 0x40),
                            0x80 + (code % 0x40)
                        )
                    end
                else
                    error("invalid escape at " .. pos)
                end
                pos = pos + 1
            else
                buf[#buf + 1] = c
                pos = pos + 1
            end
        end
        error("unterminated string")
    end

    local function parse_number()
        local s = str:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos)
        if not s or #s == 0 then
            error("invalid number at " .. pos)
        end
        pos = pos + #s
        local n = tonumber(s)
        if not n then error("bad number at " .. pos) end
        return n
    end

    local function parse_array()
        pos = pos + 1 -- skip '['
        local arr = {}
        skip_ws()
        if str:sub(pos, pos) == ']' then
            pos = pos + 1
            return arr
        end
        while true do
            skip_ws()
            arr[#arr + 1] = parse_value()
            skip_ws()
            local c = str:sub(pos, pos)
            if c == ']' then
                pos = pos + 1
                return arr
            elseif c == ',' then
                pos = pos + 1
            else
                error("expected ',' or ']' at " .. pos)
            end
        end
    end

    local function parse_object()
        pos = pos + 1 -- skip '{'
        local obj = {}
        skip_ws()
        if str:sub(pos, pos) == '}' then
            pos = pos + 1
            return obj
        end
        while true do
            skip_ws()
            if str:sub(pos, pos) ~= '"' then
                error("expected string key at " .. pos)
            end
            local key = parse_string()
            skip_ws()
            if str:sub(pos, pos) ~= ':' then
                error("expected ':' at " .. pos)
            end
            pos = pos + 1
            skip_ws()
            obj[key] = parse_value()
            skip_ws()
            local c = str:sub(pos, pos)
            if c == '}' then
                pos = pos + 1
                return obj
            elseif c == ',' then
                pos = pos + 1
            else
                error("expected ',' or '}' at " .. pos)
            end
        end
    end

    parse_value = function()
        skip_ws()
        if pos > len then error("unexpected end of JSON") end
        local c = str:sub(pos, pos)
        if c == '"' then
            return parse_string()
        elseif c == '{' then
            return parse_object()
        elseif c == '[' then
            return parse_array()
        elseif c == 't' and str:sub(pos, pos + 3) == "true" then
            pos = pos + 4
            return true
        elseif c == 'f' and str:sub(pos, pos + 4) == "false" then
            pos = pos + 5
            return false
        elseif c == 'n' and str:sub(pos, pos + 3) == "null" then
            pos = pos + 4
            return nil
        else
            return parse_number()
        end
    end

    local ok, res = pcall(function()
        local v = parse_value()
        skip_ws()
        if pos <= len then
            error("trailing characters at " .. pos)
        end
        return v
    end)

    if not ok then
        return nil, res
    end
    return res
end

return json
