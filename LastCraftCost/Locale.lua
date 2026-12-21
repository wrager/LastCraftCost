local _, ns = ...

local locales = {
    enUS = {
        lastCraft = "Last crafted", age = "%dd ago", unit = "each",
        saleProfit = "Profit:", quantity = "/ %d items", single = "/ 1 item",
        breakEven = "Auction: break-even", profit = "Auction: profit",
        pricePriority = "Preferred price source",
        pricePriorityHint = "Use the other addon only if this one has no price for the item. Saved craft costs stay the same.",
        months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
    },
    ruRU = {
        lastCraft = "Последнее изготовление", age = "%d дн.", unit = "/ шт.",
        saleProfit = "Выгода:", quantity = "/ %d шт.",
        breakEven = "Аукцион: без убытка от", profit = "Аукцион: прибыль",
        pricePriority = "Приоритетный источник цен",
        pricePriorityHint = "Если выбранный аддон не знает цену предмета, LastCraftCost запрашивает её у второго. Сохранённая себестоимость не меняется.",
        months = { "янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен", "окт", "ноя", "дек" },
    },
    deDE = {
        lastCraft = "Zuletzt hergestellt", age = "vor %d Tg.", unit = "/ Stk.",
        saleProfit = "Gewinn:", quantity = "/ %d Stk.",
        breakEven = "Auktion: Kostendeckung", profit = "Auktion: Gewinn",
        pricePriority = "Bevorzugte Preisquelle",
        pricePriorityHint = "Das andere Addon wird nur abgefragt, wenn dieses keinen Preis für den Gegenstand hat. Gespeicherte Herstellungskosten bleiben unverändert.",
        months = { "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez." }, daySuffix = ". ",
    },
    esES = {
        lastCraft = "Última fabricación", age = "hace %d d", unit = "/ ud.",
        saleProfit = "Beneficio:", quantity = "/ %d uds.", single = "/ 1 ud.",
        breakEven = "Subasta: precio mínimo", profit = "Subasta: beneficio",
        pricePriority = "Fuente de precios preferida",
        pricePriorityHint = "Solo se consulta el otro accesorio si el elegido no tiene precio para el objeto. Los costes de fabricación guardados no cambian.",
        months = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic" },
    },
    frFR = {
        lastCraft = "Dernière fabrication", age = "il y a %d j", unit = "/ unité",
        saleProfit = "Bénéfice :", quantity = "/ %d unités", single = "/ 1 unité",
        breakEven = "Enchères : seuil de rentabilité", profit = "Enchères : bénéfice",
        pricePriority = "Source de prix préférée",
        pricePriorityHint = "L'autre addon est consulté uniquement si celui-ci ne connaît pas le prix de l'objet. Les coûts de fabrication enregistrés restent inchangés.",
        months = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." },
    },
    itIT = {
        lastCraft = "Ultima creazione", age = "%d g fa", unit = "/ unità",
        saleProfit = "Profitto:", quantity = "/ %d unità",
        breakEven = "Asta: prezzo di pareggio", profit = "Asta: profitto",
        pricePriority = "Fonte dei prezzi preferita",
        pricePriorityHint = "L'altro addon viene consultato solo se quello scelto non ha un prezzo per l'oggetto. I costi di creazione salvati restano invariati.",
        months = { "gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic" },
    },
    ptBR = {
        lastCraft = "Última fabricação", age = "há %d d", unit = "/ un.",
        saleProfit = "Lucro:", quantity = "/ %d un.",
        breakEven = "Leilão: preço de equilíbrio", profit = "Leilão: lucro",
        pricePriority = "Fonte de preços preferida",
        pricePriorityHint = "O outro addon só é consultado se o escolhido não tiver um preço para o item. Os custos de fabricação salvos não mudam.",
        months = { "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez" },
    },
    koKR = {
        lastCraft = "마지막 제작", age = "%d일 전", unit = "/개",
        saleProfit = "이익:", quantity = "/ %d개",
        breakEven = "경매: 손익분기점", profit = "경매: 이익",
        pricePriority = "우선 사용할 가격 출처",
        pricePriorityHint = "선택한 애드온에 아이템 가격이 없을 때만 다른 애드온을 사용합니다. 저장된 제작 비용은 바뀌지 않습니다.",
        monthDay = "%d월 %d일",
    },
    zhCN = {
        lastCraft = "上次制作", age = "%d天前", unit = "/件",
        saleProfit = "利润:", quantity = "/ %d件",
        breakEven = "拍卖行：保本价", profit = "拍卖行：利润",
        pricePriority = "首选价格来源",
        pricePriorityHint = "仅在所选插件没有该物品的价格时使用另一个插件。已保存的制作成本不会改变。",
        monthDay = "%d月%d日",
    },
    zhTW = {
        lastCraft = "上次製作", age = "%d天前", unit = "/件",
        saleProfit = "利潤:", quantity = "/ %d件",
        breakEven = "拍賣場：損益平衡價", profit = "拍賣場：利潤",
        pricePriority = "優先使用的價格來源",
        pricePriorityHint = "僅在所選插件沒有該物品的價格時使用另一個插件。已儲存的製作成本不會改變。",
        monthDay = "%d月%d日",
    },
}
locales.esMX = {
    lastCraft = locales.esES.lastCraft, age = locales.esES.age, unit = locales.esES.unit,
    saleProfit = "Ganancia:", quantity = locales.esES.quantity, single = locales.esES.single,
    breakEven = locales.esES.breakEven, profit = "Subasta: ganancia",
    pricePriority = locales.esES.pricePriority,
    pricePriorityHint = "Solo se consulta el otro accesorio si el elegido no tiene precio para el objeto. Los costos de fabricación guardados no cambian.",
    months = locales.esES.months,
}
locales.ptPT = locales.ptBR

ns.Text = locales[GetLocale()] or locales.enUS

function ns.CraftAge(timestamp)
    if type(timestamp) ~= "number" or not (timestamp > 0 and timestamp < math.huge) then return end
    local days = math.max(0, math.floor((time() - timestamp) / 86400))
    return ns.Text.lastCraft .. ": " .. string.format(ns.Text.age, days)
end

function ns.CraftDate(timestamp)
    local t = date("*t", timestamp)
    local day
    if ns.Text.monthDay then
        day = string.format(ns.Text.monthDay, t.month, t.day)
    else
        day = t.day .. (ns.Text.daySuffix or " ") .. ns.Text.months[t.month]
    end
    return day .. string.format(" %02d:%02d", t.hour, t.min)
end
