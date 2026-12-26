local _, ns = ...

function ns.IsReadable(value)
    if issecretvalue and issecretvalue(value) then return false end
    if canaccessvalue and not canaccessvalue(value) then return false end
    return true
end

function ns.Readable(value)
    if ns.IsReadable(value) then return value end
    return nil
end

function ns.ReadableTable(value)
    value = ns.Readable(value)
    if type(value) == "table" and (not canaccesstable or canaccesstable(value)) then
        return value
    end
end

function ns.CurrentPlayer()
    local player = GetUnitName and ns.Readable(GetUnitName("player", true))
    if type(player) ~= "string" or player == "" then
        player = UnitName and ns.Readable(UnitName("player"))
        if type(player) ~= "string" or player == "" then player = nil end
    end
    local class = UnitClass and ns.Readable(select(2, UnitClass("player")))
    if type(class) ~= "string" or class == "" then class = nil end
    return player, class
end

function ns.ShortName(fullName)
    fullName = ns.Readable(fullName)
    if type(fullName) == "string" then return fullName:match("^([^%s%-]+)") end
end

function ns.ItemID(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < 2147483648 and value == math.floor(value) then
        return value
    end
end

function ns.ValidPrice(value)
    value = ns.Readable(value)
    if type(value) == "number" and value > 0 and value < 2^53 then return value end
end

function ns.WholeCopper(value)
    value = ns.ValidPrice(value)
    if value and value == math.floor(value) then return value end
end

function ns.LinkItemID(link)
    link = ns.Readable(link)
    if type(link) ~= "string" then return end
    local id, delimiter = link:match("^item:(%d+)(.?)")
    if not id then id, delimiter = link:match("|Hitem:(%d+)(.?)") end
    if delimiter == "" or delimiter == ":" or delimiter == "|" then return ns.ItemID(tonumber(id)) end
end

function ns.MatchingLink(itemID, link)
    itemID = ns.ItemID(itemID)
    if itemID and ns.LinkItemID(link) == itemID then return link end
end

function ns.DisplayItemName(text)
    text = ns.Readable(text)
    if type(text) ~= "string" then return end
    -- A doubled pipe is literal even when followed by a color or reset code.
    text = text:gsub("||", "\1")
    for segment in text:gmatch("|c(.-)|r") do
        local name = segment:match("^%x%x%x%x%x%x%x%x(.*)") or segment:match("^n[^:|]+:(.*)")
        if name then
            name = name:gsub("%s*|[AT][^|]+|[at]%s*$", "")
            if name ~= "" then return (name:gsub("\1", "||")) end
        end
    end
end
