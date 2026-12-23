function GetMoneyString(value, separateThousands)
    assert(separateThousands == true and value >= 0)
    return "<fallback:" .. value .. ">"
end

local function coins(value, size)
    assert(value >= 0 and size == 10)
    return "<" .. value .. ">"
end
C_CurrencyInfo = { GetCoinTextureString = coins }
function createRegion()
    local frame = { labels = {}, textures = {}, scripts = {} }
    function frame:ClearAllPoints() self.point = nil end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:SetWordWrap(value) self.wrapped = value end
    function frame:SetText(value) self.text = value end
    function frame:SetTextColor(...) self.color = { ... } end
    function frame:GetStringWidth() return #(self.text or "") * 5 end
    function frame:SetShown(value) self.hidden = not value end
    function frame:Hide() self.hidden = true end
    function frame:Show() self.hidden = false end
    function frame:CreateFontString(_, layer, font)
        local label = createRegion()
        label.font = font
        table.insert(self.labels, label)
        return label
    end
    function frame:CreateTexture()
        local texture = createRegion()
        function texture:SetTexture(path) self.path = path end
        function texture:SetSize(w, h) self.width, self.height = w, h end
        function texture:SetTexCoord(...) self.coords = { ... } end
        function texture:SetVertexColor(...) self.color = { ... } end
        table.insert(self.textures, texture)
        return texture
    end
    function frame:HookScript(name, fn)
        assert(not self.scripts[name], name)
        self.scripts[name] = fn
    end
    return frame
end

function hooksecurefunc(owner, name, fn)
    local original = assert(owner[name])
    owner[name] = function(...)
        original(...)
        fn(...)
    end
end
