local _, ns = ...

local locales = {
    enUS = {
        lastCraft = "Last crafted", age = "%dd ago", unit = "each",
        saleProfit = "Profit:", quantity = "/ %d items", single = "/ 1 item",
        profit = "Profit", fee = "Fee", auctionPrice = "Auction price",
        shiftDetails = "Details on Shift", shiftHint = "Shift - details",
        pricePriority = "Preferred price source",
        pricePriorityHint = "Use the other addon only if this one has no price for the item. Saved craft costs stay the same.",
        saleCost = "Last crafted:",
        tsmUI = "Show in TradeSkillMaster auction window",
        tsmUIHint = "Show cost, profit and bag markers inside TradeSkillMaster sale forms and bag list.",
        statusInactive = "Inactive: enable Auctionator or TradeSkillMaster to record crafts and show estimates.",
        statusDegraded = "Auction window estimates were paused after an interface error. Reload the UI after updating your addons.",
        months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
    },
    ruRU = {
        lastCraft = "Последний крафт", age = "%d дн.", unit = "/шт.",
        saleProfit = "Прибыль:", quantity = "/%d шт.", decimal = ",",
        profit = "Прибыль", fee = "Комиссия", auctionPrice = "Цена на аукционе",
        shiftDetails = "Подробности по Shift", shiftHint = "Shift - подробности",
        pricePriority = "Приоритетный источник цен",
        pricePriorityHint = "Если выбранный аддон не знает цену предмета, LastCraftCost запрашивает её у второго. Сохранённая себестоимость не меняется.",
        saleCost = "Последнее изготовление:",
        tsmUI = "Показывать в окне аукциона TradeSkillMaster",
        tsmUIHint = "Показывать себестоимость и прибыль в формах продажи, а также метки в списке предметов в сумках TradeSkillMaster.",
        statusInactive = "Неактивен: включите Auctionator или TradeSkillMaster для записи изготовления и показа оценок.",
        statusDegraded = "Показ оценок в окне аукциона приостановлен после ошибки интерфейса. Перезагрузите интерфейс после обновления аддонов.",
        months = { "янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен", "окт", "ноя", "дек" },
    },
    deDE = {
        lastCraft = "Zuletzt hergestellt", age = "vor %d Tg.", unit = "/ Stk.",
        saleProfit = "Gewinn:", quantity = "/ %d Stk.",
        profit = "Gewinn", fee = "Gebühr", auctionPrice = "Auktionspreis", decimal = ",",
        shiftDetails = "Details mit Shift anzeigen", shiftHint = "Shift - Details",
        pricePriority = "Bevorzugte Preisquelle",
        pricePriorityHint = "Das andere Addon wird nur abgefragt, wenn dieses keinen Preis für den Gegenstand hat. Gespeicherte Herstellungskosten bleiben unverändert.",
        saleCost = "Zuletzt hergestellt:",
        tsmUI = "Im Auktionsfenster von TradeSkillMaster anzeigen",
        tsmUIHint = "Kosten, Gewinn und Taschenmarkierungen in Verkaufsformularen und Taschenliste von TradeSkillMaster anzeigen.",
        statusInactive = "Inaktiv: Aktiviere Auctionator oder TradeSkillMaster, um Herstellkosten aufzuzeichnen und anzuzeigen.",
        statusDegraded = "Eine Auktionsfenster-Anzeige wurde nach einem Schnittstellenfehler pausiert. Lade das UI nach Addon-Updates neu.",
        months = { "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez." }, daySuffix = ". ",
    },
    esES = {
        lastCraft = "Última fabricación", age = "hace %d d", unit = "/ ud.",
        saleProfit = "Beneficio:", quantity = "/ %d uds.", single = "/ 1 ud.",
        profit = "Beneficio", fee = "Comisión", auctionPrice = "Precio de subasta", decimal = ",",
        shiftDetails = "Mostrar detalles con Shift", shiftHint = "Shift - detalles",
        pricePriority = "Fuente de precios preferida",
        pricePriorityHint = "Solo se consulta el otro accesorio si el elegido no tiene precio para el objeto. Los costes de fabricación guardados no cambian.",
        saleCost = "Última fabricación:",
        tsmUI = "Mostrar en la ventana de subastas de TradeSkillMaster",
        tsmUIHint = "Muestra el coste y el beneficio en los formularios de venta y las marcas en la lista de objetos de las bolsas de TradeSkillMaster.",
        statusInactive = "Inactivo: activa Auctionator o TradeSkillMaster para registrar fabricaciones y mostrar estimaciones.",
        statusDegraded = "Se han suspendido las estimaciones en la ventana de subastas por un error de interfaz. Recarga la interfaz tras actualizar los accesorios.",
        months = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic" },
    },
    frFR = {
        lastCraft = "Dernière fabrication", age = "il y a %d j", unit = "/ unité",
        saleProfit = "Bénéfice :", quantity = "/ %d unités", single = "/ 1 unité",
        profit = "Bénéfice", fee = "Commission", auctionPrice = "Prix aux enchères", decimal = ",",
        shiftDetails = "Afficher les détails avec Shift", shiftHint = "Shift - détails",
        pricePriority = "Source de prix préférée",
        pricePriorityHint = "L'autre addon est consulté uniquement si celui-ci ne connaît pas le prix de l'objet. Les coûts de fabrication enregistrés restent inchangés.",
        saleCost = "Dernière fabrication :",
        tsmUI = "Afficher dans la fenêtre d'enchères TradeSkillMaster",
        tsmUIHint = "Affiche le coût et le bénéfice dans les formulaires de vente et les marqueurs dans la liste des objets des sacs de TradeSkillMaster.",
        statusInactive = "Inactif : activez Auctionator ou TradeSkillMaster pour enregistrer les fabrications et afficher les estimations.",
        statusDegraded = "L'affichage des estimations dans la fenêtre d'enchères a été suspendu après une erreur d'interface. Rechargez l'interface après avoir mis à jour les addons.",
        months = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." },
    },
    itIT = {
        lastCraft = "Ultima creazione", age = "%d g fa", unit = "/ unità",
        saleProfit = "Profitto:", quantity = "/ %d unità",
        profit = "Profitto", fee = "Commissione", auctionPrice = "Prezzo d'asta", decimal = ",",
        shiftDetails = "Mostra dettagli con Shift", shiftHint = "Shift - dettagli",
        pricePriority = "Fonte dei prezzi preferita",
        pricePriorityHint = "L'altro addon viene consultato solo se quello scelto non ha un prezzo per l'oggetto. I costi di creazione salvati restano invariati.",
        saleCost = "Ultima creazione:",
        tsmUI = "Mostra nella finestra d'asta di TradeSkillMaster",
        tsmUIHint = "Mostra costo e profitto nei moduli di vendita e gli indicatori nella lista degli oggetti nelle borse di TradeSkillMaster.",
        statusInactive = "Inattivo: attiva Auctionator o TradeSkillMaster per registrare le creazioni e mostrare le stime.",
        statusDegraded = "Le stime nella finestra d'asta sono state sospese per un errore dell'interfaccia. Ricarica l'interfaccia dopo aver aggiornato gli addon.",
        months = { "gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic" },
    },
    ptBR = {
        lastCraft = "Última fabricação", age = "há %d d", unit = "/ un.",
        saleProfit = "Lucro:", quantity = "/ %d un.",
        profit = "Lucro", fee = "Comissão", auctionPrice = "Preço no leilão", decimal = ",",
        shiftDetails = "Mostrar detalhes com Shift", shiftHint = "Shift - detalhes",
        pricePriority = "Fonte de preços preferida",
        pricePriorityHint = "O outro addon só é consultado se o escolhido não tiver um preço para o item. Os custos de fabricação salvos não mudam.",
        saleCost = "Última fabricação:",
        tsmUI = "Mostrar na janela de leilão do TradeSkillMaster",
        tsmUIHint = "Mostra o custo e o lucro nos formulários de venda e os marcadores na lista de itens das bolsas do TradeSkillMaster.",
        statusInactive = "Inativo: ative o Auctionator ou o TradeSkillMaster para registrar fabricações e mostrar estimativas.",
        statusDegraded = "Um erro de interface interrompeu a exibição das estimativas na janela de leilão. Recarregue a interface após atualizar os addons.",
        months = { "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez" },
    },
    koKR = {
        lastCraft = "마지막 제작", age = "%d일 전", unit = "/ 개",
        saleProfit = "이익:", quantity = "/ %d개",
        profit = "이익", fee = "수수료", auctionPrice = "경매장 가격",
        shiftDetails = "Shift 키로 세부 정보 표시", shiftHint = "Shift - 세부 정보",
        pricePriority = "우선 사용할 가격 출처",
        pricePriorityHint = "선택한 애드온에 아이템 가격이 없을 때만 다른 애드온을 사용합니다. 저장된 제작 비용은 바뀌지 않습니다.",
        saleCost = "마지막 제작:",
        tsmUI = "TradeSkillMaster 경매 창에 표시",
        tsmUIHint = "TradeSkillMaster 판매 양식에 제작 비용과 예상 이익을 표시하고 가방 목록에 표시기를 추가합니다.",
        statusInactive = "비활성화됨: 제작 비용을 기록하고 예상치를 보려면 Auctionator 또는 TradeSkillMaster를 활성화하세요.",
        statusDegraded = "인터페이스 오류로 경매 창 표시가 일시 중지되었습니다. 애드온 업데이트 후 UI를 다시 불러오세요.",
        monthDay = "%d월 %d일",
    },
    zhCN = {
        lastCraft = "上次制作", age = "%d天前", unit = "/件",
        saleProfit = "利润：", quantity = "/ %d件",
        profit = "利润", fee = "手续费", auctionPrice = "拍卖行价格",
        shiftDetails = "按住 Shift 显示详情", shiftHint = "Shift - 详情",
        pricePriority = "首选价格来源",
        pricePriorityHint = "仅在所选插件没有该物品的价格时使用另一个插件。已保存的制作成本不会改变。",
        saleCost = "上次制作：",
        tsmUI = "在 TradeSkillMaster 拍卖窗口中显示",
        tsmUIHint = "在 TradeSkillMaster 出售表单和背包列表中显示制作成本、利润和标记。",
        statusInactive = "未激活：请启用 Auctionator 或 TradeSkillMaster 以记录制作成本并显示估算。",
        statusDegraded = "由于界面错误，拍卖窗口已暂停显示估算结果。更新插件后请重新加载界面。",
        monthDay = "%d月%d日",
    },
    zhTW = {
        lastCraft = "上次製作", age = "%d天前", unit = "/件",
        saleProfit = "利潤：", quantity = "/ %d件",
        profit = "利潤", fee = "手續費", auctionPrice = "拍賣場價格",
        shiftDetails = "按住 Shift 顯示詳情", shiftHint = "Shift - 詳情",
        pricePriority = "優先使用的價格來源",
        pricePriorityHint = "僅在所選插件沒有該物品的價格時使用另一個插件。已儲存的製作成本不會改變。",
        saleCost = "上次製作：",
        tsmUI = "在 TradeSkillMaster 拍賣視窗中顯示",
        tsmUIHint = "在 TradeSkillMaster 出售表單和背包清單中顯示製作成本、利潤和標記。",
        statusInactive = "未啟用：請啟用 Auctionator 或 TradeSkillMaster 以記錄製作成本並顯示估算。",
        statusDegraded = "由於介面錯誤，拍賣視窗已暫停顯示估算結果。更新插件後請重新載入介面。",
        monthDay = "%d月%d日",
    },
}
locales.esMX = {
    lastCraft = locales.esES.lastCraft, age = locales.esES.age, unit = locales.esES.unit,
    saleProfit = "Ganancia:", quantity = locales.esES.quantity, single = locales.esES.single,
    profit = "Ganancia", fee = locales.esES.fee, auctionPrice = locales.esES.auctionPrice,
    shiftDetails = locales.esES.shiftDetails, shiftHint = locales.esES.shiftHint,
    pricePriority = locales.esES.pricePriority,
    pricePriorityHint = "Solo se consulta el otro accesorio si el elegido no tiene precio para el objeto. Los costos de fabricación guardados no cambian.",
    saleCost = locales.esES.saleCost,
    tsmUI = locales.esES.tsmUI,
    tsmUIHint = "Muestra el costo y la ganancia en los formularios de venta y las marcas en la lista de objetos de las bolsas de TradeSkillMaster.",
    statusInactive = locales.esES.statusInactive,
    statusDegraded = locales.esES.statusDegraded,
    months = locales.esES.months,
}
locales.ptPT = locales.ptBR

ns.Text = locales[GetLocale()] or locales.enUS

function ns.WithUnit(moneyText, quantity)
    local suffix = quantity and quantity > 1 and string.format(ns.Text.quantity, quantity) or ns.Text.unit
    return moneyText .. (ns.Text == locales.ruRU and "" or " ") .. suffix
end

function ns.FormatPercent(profit, materials)
    if profit == 0 then return "0%" end
    local percent = math.abs(profit) * 100 / materials
    local value = percent < 0.05 and "<0.1" or string.format("%.1f", percent)
    local sign = profit > 0 and "+" or "-"
    return sign .. value:gsub("[.,]", ns.Text.decimal or ".") .. "%"
end

local function validTimestamp(ts)
    ts = ns.Readable(ts)
    if type(ts) ~= "number" or not (ts > 0 and ts <= 4102444800) then return end
    local ok, t = pcall(date, "*t", ts)
    if ok and type(t) == "table" and type(t.month) == "number" and t.month >= 1 and t.month <= 12
        and type(t.day) == "number" and type(t.hour) == "number" and type(t.min) == "number" then
        return t
    end
end

function ns.CraftAge(timestamp)
    if not validTimestamp(timestamp) then return nil end
    local days = math.max(0, math.floor((time() - timestamp) / 86400))
    local separator = ns.Text.saleCost:sub(-1) == ":" and " " or ""
    local label = ns.Text == locales.ruRU and ns.Text.lastCraft or ns.Text.saleCost
    return label .. separator .. string.format(ns.Text.age, days)
end

function ns.CraftDate(timestamp)
    local t = validTimestamp(timestamp)
    if not t then return nil end
    local day
    if ns.Text.monthDay then
        day = string.format(ns.Text.monthDay, t.month, t.day)
    else
        day = t.day .. (ns.Text.daySuffix or " ") .. ns.Text.months[t.month]
    end
    return day .. string.format(" %02d:%02d", t.hour, t.min)
end
