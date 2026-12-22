local _, ns = ...

local locales = {
    enUS = {
        lastCraft = "Last crafted", age = "%dd ago", unit = "each",
        saleProfit = "Profit:", quantity = "/ %d items", single = "/ 1 item",
        breakEven = "Auction: break-even", profit = "Auction: profit",
        pricePriority = "Preferred price source",
        pricePriorityHint = "Use the other addon only if this one has no price for the item. Saved craft costs stay the same.",
        saleCost = "Last crafted:",
        tsmUI = "Show in TradeSkillMaster auction window",
        tsmUIHint = "Show cost, profit and bag markers inside TradeSkillMaster sale forms and bag list.",
        inactiveTitle = "No price source available", degradedTitle = "Auction overlay paused",
        statusInactive = "Inactive: enable Auctionator or TradeSkillMaster to record crafts and show estimates.",
        statusDegraded = "An auction window overlay was paused after an interface error. Reload UI after updating addons.",
        months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
    },
    ruRU = {
        lastCraft = "Последнее изготовление", age = "%d дн. назад", unit = "/ шт.",
        saleProfit = "Прибыль:", quantity = "/ %d шт.",
        breakEven = "Аукцион: безубыточность", profit = "Аукцион: прибыль",
        pricePriority = "Приоритетный источник цен",
        pricePriorityHint = "Если выбранный аддон не знает цену предмета, LastCraftCost запрашивает её у второго. Сохранённая себестоимость не меняется.",
        saleCost = "Последнее изготовление:",
        tsmUI = "Показывать в окне аукциона TradeSkillMaster",
        tsmUIHint = "Показывать себестоимость и прибыль в формах продажи, а также метки в списке предметов в сумках TradeSkillMaster.",
        inactiveTitle = "Нет источника цен", degradedTitle = "Показ оценок в окне аукциона приостановлен",
        statusInactive = "Неактивен: включите Auctionator или TradeSkillMaster для записи изготовления и показа оценок.",
        statusDegraded = "Показ оценок в окне аукциона приостановлен после ошибки интерфейса. Перезагрузите интерфейс после обновления аддонов.",
        months = { "янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен", "окт", "ноя", "дек" },
    },
    deDE = {
        lastCraft = "Zuletzt hergestellt", age = "vor %d Tg.", unit = "/ Stk.",
        saleProfit = "Gewinn:", quantity = "/ %d Stk.",
        breakEven = "Auktion: Kostendeckung", profit = "Auktion: Gewinn",
        pricePriority = "Bevorzugte Preisquelle",
        pricePriorityHint = "Das andere Addon wird nur abgefragt, wenn dieses keinen Preis für den Gegenstand hat. Gespeicherte Herstellungskosten bleiben unverändert.",
        saleCost = "Zuletzt hergestellt:",
        tsmUI = "Im Auktionsfenster von TradeSkillMaster anzeigen",
        tsmUIHint = "Kosten, Gewinn und Taschenmarkierungen in Verkaufsformularen und Taschenliste von TradeSkillMaster anzeigen.",
        inactiveTitle = "Keine Preisquelle verfügbar", degradedTitle = "Anzeige im Auktionsfenster pausiert",
        statusInactive = "Inaktiv: Aktiviere Auctionator oder TradeSkillMaster, um Herstellkosten aufzuzeichnen und anzuzeigen.",
        statusDegraded = "Eine Auktionsfenster-Anzeige wurde nach einem Schnittstellenfehler pausiert. Lade das UI nach Addon-Updates neu.",
        months = { "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez." }, daySuffix = ". ",
    },
    esES = {
        lastCraft = "Última fabricación", age = "hace %d d", unit = "/ ud.",
        saleProfit = "Beneficio:", quantity = "/ %d uds.", single = "/ 1 ud.",
        breakEven = "Subasta: precio mínimo", profit = "Subasta: beneficio",
        pricePriority = "Fuente de precios preferida",
        pricePriorityHint = "Solo se consulta el otro accesorio si el elegido no tiene precio para el objeto. Los costes de fabricación guardados no cambian.",
        saleCost = "Última fabricación:",
        tsmUI = "Mostrar en la ventana de subastas de TradeSkillMaster",
        tsmUIHint = "Muestra el coste y el beneficio en los formularios de venta y las marcas en la lista de objetos de las bolsas de TradeSkillMaster.",
        inactiveTitle = "No hay fuentes de precios disponibles", degradedTitle = "Indicadores de subastas en pausa",
        statusInactive = "Inactivo: activa Auctionator o TradeSkillMaster para registrar fabricaciones y mostrar estimaciones.",
        statusDegraded = "Una superposición de subastas se pausó tras un error de interfaz. Recarga la interfaz tras actualizar accesorios.",
        months = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic" },
    },
    frFR = {
        lastCraft = "Dernière fabrication", age = "il y a %d j", unit = "/ unité",
        saleProfit = "Bénéfice :", quantity = "/ %d unités", single = "/ 1 unité",
        breakEven = "Enchères : seuil de rentabilité", profit = "Enchères : bénéfice",
        pricePriority = "Source de prix préférée",
        pricePriorityHint = "L'autre addon est consulté uniquement si celui-ci ne connaît pas le prix de l'objet. Les coûts de fabrication enregistrés restent inchangés.",
        saleCost = "Dernière fabrication :",
        tsmUI = "Afficher dans la fenêtre d'enchères TradeSkillMaster",
        tsmUIHint = "Affiche le coût et le bénéfice dans les formulaires de vente et les marqueurs dans la liste des objets des sacs de TradeSkillMaster.",
        inactiveTitle = "Aucune source de prix disponible", degradedTitle = "Affichage des estimations suspendu aux enchères",
        statusInactive = "Inactif : activez Auctionator ou TradeSkillMaster pour enregistrer les fabrications et afficher les estimations.",
        statusDegraded = "Une superposition d'enchères a été suspendue après une erreur d'interface. Rechargez l'interface après mise à jour.",
        months = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." },
    },
    itIT = {
        lastCraft = "Ultima creazione", age = "%d g fa", unit = "/ unità",
        saleProfit = "Profitto:", quantity = "/ %d unità",
        breakEven = "Asta: prezzo di pareggio", profit = "Asta: profitto",
        pricePriority = "Fonte dei prezzi preferita",
        pricePriorityHint = "L'altro addon viene consultato solo se quello scelto non ha un prezzo per l'oggetto. I costi di creazione salvati restano invariati.",
        saleCost = "Ultima creazione:",
        tsmUI = "Mostra nella finestra d'asta di TradeSkillMaster",
        tsmUIHint = "Mostra costo e profitto nei moduli di vendita e gli indicatori nella lista degli oggetti nelle borse di TradeSkillMaster.",
        inactiveTitle = "Nessuna fonte di prezzi disponibile", degradedTitle = "Indicatori delle aste in pausa",
        statusInactive = "Inattivo: attiva Auctionator o TradeSkillMaster per registrare le creazioni e mostrare le stime.",
        statusDegraded = "Una sovrapposizione dell'asta è stata sospesa dopo un errore di interfaccia. Ricarica l'interfaccia dopo gli aggiornamenti.",
        months = { "gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic" },
    },
    ptBR = {
        lastCraft = "Última fabricação", age = "há %d d", unit = "/ un.",
        saleProfit = "Lucro:", quantity = "/ %d un.",
        breakEven = "Leilão: preço de equilíbrio", profit = "Leilão: lucro",
        pricePriority = "Fonte de preços preferida",
        pricePriorityHint = "O outro addon só é consultado se o escolhido não tiver um preço para o item. Os custos de fabricação salvos não mudam.",
        saleCost = "Última fabricação:",
        tsmUI = "Mostrar na janela de leilão do TradeSkillMaster",
        tsmUIHint = "Mostra o custo e o lucro nos formulários de venda e os marcadores na lista de itens das bolsas do TradeSkillMaster.",
        inactiveTitle = "Nenhuma fonte de preços disponível", degradedTitle = "Indicadores de leilão em pausa",
        statusInactive = "Inativo: ative o Auctionator ou o TradeSkillMaster para registrar fabricações e mostrar estimativas.",
        statusDegraded = "Uma sobreposição de leilão foi pausada após um erro de interface. Recarregue a interface após atualizar addons.",
        months = { "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez" },
    },
    koKR = {
        lastCraft = "마지막 제작", age = "%d일 전", unit = "/ 개",
        saleProfit = "이익:", quantity = "/ %d개",
        breakEven = "경매: 손익분기점", profit = "경매: 이익",
        pricePriority = "우선 사용할 가격 출처",
        pricePriorityHint = "선택한 애드온에 아이템 가격이 없을 때만 다른 애드온을 사용합니다. 저장된 제작 비용은 바뀌지 않습니다.",
        saleCost = "마지막 제작:",
        tsmUI = "TradeSkillMaster 경매 창에 표시",
        tsmUIHint = "TradeSkillMaster 판매 양식에 제작 비용과 예상 이익을 표시하고 가방 목록에 표시기를 추가합니다.",
        inactiveTitle = "가격 정보 제공 애드온 없음", degradedTitle = "경매 창 표시 일시 중지",
        statusInactive = "비활성화됨: 제작 비용을 기록하고 예상치를 보려면 Auctionator 또는 TradeSkillMaster를 활성화하세요.",
        statusDegraded = "인터페이스 오류로 경매 창 표시가 일시 중지되었습니다. 애드온 업데이트 후 UI를 다시 불러오세요.",
        monthDay = "%d월 %d일",
    },
    zhCN = {
        lastCraft = "上次制作", age = "%d天前", unit = "/件",
        saleProfit = "利润：", quantity = "/ %d件",
        breakEven = "拍卖行：保本价", profit = "拍卖行：利润",
        pricePriority = "首选价格来源",
        pricePriorityHint = "仅在所选插件没有该物品的价格时使用另一个插件。已保存的制作成本不会改变。",
        saleCost = "上次制作：",
        tsmUI = "在 TradeSkillMaster 拍卖窗口中显示",
        tsmUIHint = "在 TradeSkillMaster 出售表单和背包列表中显示制作成本、利润和标记。",
        inactiveTitle = "没有可用的价格来源", degradedTitle = "拍卖窗口估算显示已暂停",
        statusInactive = "未激活：请启用 Auctionator 或 TradeSkillMaster 以记录制作成本并显示估算。",
        statusDegraded = "拍卖窗口叠加层因界面错误已暂停。更新插件后请重新加载界面。",
        monthDay = "%d月%d日",
    },
    zhTW = {
        lastCraft = "上次製作", age = "%d天前", unit = "/件",
        saleProfit = "利潤：", quantity = "/ %d件",
        breakEven = "拍賣場：損益平衡價", profit = "拍賣場：利潤",
        pricePriority = "優先使用的價格來源",
        pricePriorityHint = "僅在所選插件沒有該物品的價格時使用另一個插件。已儲存的製作成本不會改變。",
        saleCost = "上次製作：",
        tsmUI = "在 TradeSkillMaster 拍賣視窗中顯示",
        tsmUIHint = "在 TradeSkillMaster 出售表單和背包清單中顯示製作成本、利潤和標記。",
        inactiveTitle = "沒有可用的價格來源", degradedTitle = "拍賣視窗估算顯示已暫停",
        statusInactive = "未啟用：請啟用 Auctionator 或 TradeSkillMaster 以記錄製作成本並顯示估算。",
        statusDegraded = "拍賣視窗疊加層因介面錯誤已暫停。更新插件後請重新載入介面。",
        monthDay = "%d月%d日",
    },
}
locales.esMX = {
    lastCraft = locales.esES.lastCraft, age = locales.esES.age, unit = locales.esES.unit,
    saleProfit = "Ganancia:", quantity = locales.esES.quantity, single = locales.esES.single,
    breakEven = locales.esES.breakEven, profit = "Subasta: ganancia",
    pricePriority = locales.esES.pricePriority,
    pricePriorityHint = "Solo se consulta el otro accesorio si el elegido no tiene precio para el objeto. Los costos de fabricación guardados no cambian.",
    saleCost = locales.esES.saleCost,
    tsmUI = locales.esES.tsmUI,
    tsmUIHint = "Muestra el costo y la ganancia en los formularios de venta y las marcas en la lista de objetos de las bolsas de TradeSkillMaster.",
    inactiveTitle = locales.esES.inactiveTitle, degradedTitle = locales.esES.degradedTitle,
    statusInactive = locales.esES.statusInactive,
    statusDegraded = locales.esES.statusDegraded,
    months = locales.esES.months,
}
locales.ptPT = locales.ptBR

ns.Text = locales[GetLocale()] or locales.enUS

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
    return ns.Text.saleCost .. separator .. string.format(ns.Text.age, days)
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
