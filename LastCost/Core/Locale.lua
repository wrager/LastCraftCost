local _, ns = ...

local locales = {
    enUS = {
        sourceCraft = "LastCost: Crafted", sourceVendor = "LastCost: Vendor buy", sourceAuction = "LastCost: Auction buy",
        age = "%dd ago", unit = "each",
        saleProfit = "Profit:", quantity = "/ %d items", single = "/ 1 item",
        profit = "Profit",
        shiftDetails = "Details on Shift", shiftHint = "Shift - details",
        pricePriority = "Preferred price source",
        pricePriorityHint = "If the preferred addon has no price, LastCost checks the other one. Without Auctionator or TradeSkillMaster, LastCost still records vendor and auction purchases and shows saved costs. Craft cost recording and market quotes are disabled.",
        tsmUI = "Show in TradeSkillMaster auction window",
        tsmUIHint = "Show cost, profit and bag markers inside TradeSkillMaster sale forms and bag list.",
        statusInactive = "Vendor and auction purchases are still recorded and saved costs are shown. Enable Auctionator or TradeSkillMaster to record craft costs and show market quotes.",
        statusDegraded = "Auction window estimates were paused after an interface error. Reload the UI after updating your addons.",
        months = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" },
    },
    ruRU = {
        sourceCraft = "LastCost: Создание", sourceVendor = "LastCost: Покупка у торговца", sourceAuction = "LastCost: Покупка на аукционе",
        age = "%d дн.", unit = "/шт.",
        saleProfit = "Прибыль:", quantity = "/%d шт.", decimal = ",",
        profit = "Прибыль",
        shiftDetails = "Подробности по Shift", shiftHint = "Shift - подробности",
        pricePriority = "Приоритетный источник цен",
        pricePriorityHint = "Если выбранный аддон не знает цену предмета, LastCost запрашивает её у второго. Без Auctionator или TradeSkillMaster LastCost продолжает записывать покупки у торговцев и на аукционе и показывать сохранённые цены. Запись стоимости изготовления и показ рыночных цен отключены.",
        tsmUI = "Показывать в окне аукциона TradeSkillMaster",
        tsmUIHint = "Показывать сохранённую стоимость и прибыль в формах продажи, а также метки в списке предметов в сумках TradeSkillMaster.",
        statusInactive = "Покупки у торговцев и на аукционе по-прежнему записываются, а сохранённые цены отображаются. Включите Auctionator или TradeSkillMaster для записи стоимости изготовления и показа рыночных цен.",
        statusDegraded = "Показ оценок в окне аукциона приостановлен после ошибки интерфейса. Перезагрузите интерфейс после обновления аддонов.",
        months = { "янв", "фев", "мар", "апр", "май", "июн", "июл", "авг", "сен", "окт", "ноя", "дек" },
    },
    deDE = {
        sourceCraft = "LastCost: Herstellung", sourceVendor = "LastCost: Händlerkauf", sourceAuction = "LastCost: Auktionskauf",
        age = "vor %d Tg.", unit = "/ Stk.",
        saleProfit = "Gewinn:", quantity = "/ %d Stk.",
        profit = "Gewinn", decimal = ",",
        shiftDetails = "Details mit Shift anzeigen", shiftHint = "Shift - Details",
        pricePriority = "Bevorzugte Preisquelle",
        pricePriorityHint = "Wenn das bevorzugte Addon keinen Preis kennt, fragt LastCost das andere ab. Ohne Auctionator oder TradeSkillMaster werden Händler- und Auktionskäufe weiterhin erfasst und gespeicherte Kosten angezeigt. Die Erfassung von Herstellungskosten und die Anzeige von Marktpreisen sind deaktiviert.",
        tsmUI = "Im Auktionsfenster von TradeSkillMaster anzeigen",
        tsmUIHint = "Kosten, Gewinn und Taschenmarkierungen in Verkaufsformularen und Taschenliste von TradeSkillMaster anzeigen.",
        statusInactive = "Händler- und Auktionskäufe werden weiterhin erfasst und gespeicherte Kosten angezeigt. Aktiviere Auctionator oder TradeSkillMaster, um Herstellungskosten zu erfassen und Marktpreise anzuzeigen.",
        statusDegraded = "Eine Auktionsfenster-Anzeige wurde nach einem Schnittstellenfehler pausiert. Lade das UI nach Addon-Updates neu.",
        months = { "Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez." }, daySuffix = ". ",
    },
    esES = {
        sourceCraft = "LastCost: Fabricación", sourceVendor = "LastCost: Compra a un comerciante", sourceAuction = "LastCost: Compra en subasta",
        age = "hace %d d", unit = "/ ud.",
        saleProfit = "Beneficio:", quantity = "/ %d uds.", single = "/ 1 ud.",
        profit = "Beneficio", decimal = ",",
        shiftDetails = "Mostrar detalles con Shift", shiftHint = "Shift - detalles",
        pricePriority = "Fuente de precios preferida",
        pricePriorityHint = "Si el accesorio preferido no tiene precio para el objeto, LastCost consulta el otro. Sin Auctionator o TradeSkillMaster, se siguen registrando las compras a comerciantes y en subasta y se muestran los costes guardados. Se desactivan el registro de costes de fabricación y la consulta de precios de mercado.",
        tsmUI = "Mostrar en la ventana de subastas de TradeSkillMaster",
        tsmUIHint = "Muestra el coste y el beneficio en los formularios de venta y las marcas en la lista de objetos de las bolsas de TradeSkillMaster.",
        statusInactive = "Se siguen registrando las compras a comerciantes y en subasta y se muestran los costes guardados. Activa Auctionator o TradeSkillMaster para registrar los costes de fabricación y mostrar los precios de mercado.",
        statusDegraded = "Se han suspendido las estimaciones en la ventana de subastas por un error de interfaz. Recarga la interfaz tras actualizar los accesorios.",
        months = { "ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic" },
    },
    frFR = {
        sourceCraft = "LastCost : Fabrication", sourceVendor = "LastCost : Achat chez un marchand", sourceAuction = "LastCost : Achat aux enchères",
        age = "il y a %d j", unit = "/ unité", saleSuffix = " :",
        saleProfit = "Bénéfice :", quantity = "/ %d unités", single = "/ 1 unité",
        profit = "Bénéfice", decimal = ",",
        shiftDetails = "Afficher les détails avec Shift", shiftHint = "Shift - détails",
        pricePriority = "Source de prix préférée",
        pricePriorityHint = "Si l'addon préféré ne connaît pas le prix de l'objet, LastCost consulte l'autre. Sans Auctionator ou TradeSkillMaster, les achats chez les marchands et aux enchères restent enregistrés et les coûts sauvegardés restent affichés. L'enregistrement des coûts de fabrication et l'affichage des prix du marché sont désactivés.",
        tsmUI = "Afficher dans la fenêtre d'enchères TradeSkillMaster",
        tsmUIHint = "Affiche le coût et le bénéfice dans les formulaires de vente et les marqueurs dans la liste des objets des sacs de TradeSkillMaster.",
        statusInactive = "Les achats chez les marchands et aux enchères sont toujours enregistrés et les coûts sauvegardés restent affichés. Activez Auctionator ou TradeSkillMaster pour enregistrer les coûts de fabrication et afficher les prix du marché.",
        statusDegraded = "L'affichage des estimations dans la fenêtre d'enchères a été suspendu après une erreur d'interface. Rechargez l'interface après avoir mis à jour les addons.",
        months = { "janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc." },
    },
    itIT = {
        sourceCraft = "LastCost: Creazione", sourceVendor = "LastCost: Acquisto da mercante", sourceAuction = "LastCost: Acquisto all'asta",
        age = "%d g fa", unit = "/ unità",
        saleProfit = "Profitto:", quantity = "/ %d unità",
        profit = "Profitto", decimal = ",",
        shiftDetails = "Mostra dettagli con Shift", shiftHint = "Shift - dettagli",
        pricePriority = "Fonte dei prezzi preferita",
        pricePriorityHint = "Se l'addon preferito non ha un prezzo per l'oggetto, LastCost consulta l'altro. Senza Auctionator o TradeSkillMaster, gli acquisti dai mercanti e all'asta vengono ancora registrati e i costi salvati restano visibili. La registrazione dei costi di creazione e la consultazione dei prezzi di mercato sono disattivate.",
        tsmUI = "Mostra nella finestra d'asta di TradeSkillMaster",
        tsmUIHint = "Mostra costo e profitto nei moduli di vendita e gli indicatori nella lista degli oggetti nelle borse di TradeSkillMaster.",
        statusInactive = "Gli acquisti dai mercanti e all'asta vengono ancora registrati e i costi salvati restano visibili. Attiva Auctionator o TradeSkillMaster per registrare i costi di creazione e mostrare i prezzi di mercato.",
        statusDegraded = "Le stime nella finestra d'asta sono state sospese per un errore dell'interfaccia. Ricarica l'interfaccia dopo aver aggiornato gli addon.",
        months = { "gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic" },
    },
    ptBR = {
        sourceCraft = "LastCost: Fabricação", sourceVendor = "LastCost: Compra de vendedor", sourceAuction = "LastCost: Compra no leilão",
        age = "há %d d", unit = "/ un.",
        saleProfit = "Lucro:", quantity = "/ %d un.",
        profit = "Lucro", decimal = ",",
        shiftDetails = "Mostrar detalhes com Shift", shiftHint = "Shift - detalhes",
        pricePriority = "Fonte de preços preferida",
        pricePriorityHint = "Se o addon preferido não tiver um preço para o item, LastCost consulta o outro. Sem Auctionator ou TradeSkillMaster, as compras de vendedores e no leilão continuam sendo registradas e os custos salvos são exibidos. O registro de custos de fabricação e a consulta de preços de mercado ficam desativados.",
        tsmUI = "Mostrar na janela de leilão do TradeSkillMaster",
        tsmUIHint = "Mostra o custo e o lucro nos formulários de venda e os marcadores na lista de itens das bolsas do TradeSkillMaster.",
        statusInactive = "As compras de vendedores e no leilão continuam sendo registradas e os custos salvos são exibidos. Ative o Auctionator ou o TradeSkillMaster para registrar os custos de fabricação e mostrar os preços de mercado.",
        statusDegraded = "Um erro de interface interrompeu a exibição das estimativas na janela de leilão. Recarregue a interface após atualizar os addons.",
        months = { "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez" },
    },
    koKR = {
        sourceCraft = "LastCost: 제작", sourceVendor = "LastCost: 상인에게서 구매", sourceAuction = "LastCost: 경매장에서 구매",
        age = "%d일 전", unit = "/ 개",
        saleProfit = "이익:", quantity = "/ %d개",
        profit = "이익",
        shiftDetails = "Shift 키로 세부 정보 표시", shiftHint = "Shift - 세부 정보",
        pricePriority = "우선 사용할 가격 출처",
        pricePriorityHint = "우선 사용하는 애드온에 아이템 가격이 없으면 LastCost는 다른 애드온을 확인합니다. Auctionator 또는 TradeSkillMaster가 없어도 상인과 경매장에서 구매한 내역을 기록하고 저장된 비용을 표시합니다. 제작 비용 기록과 시세 조회는 비활성화됩니다.",
        tsmUI = "TradeSkillMaster 경매 창에 표시",
        tsmUIHint = "TradeSkillMaster 판매 양식에 저장된 비용과 예상 이익을 표시하고 가방 목록에 표시기를 추가합니다.",
        statusInactive = "상인과 경매장에서 구매한 내역은 계속 기록되며 저장된 비용도 표시됩니다. 제작 비용을 기록하고 시세를 보려면 Auctionator 또는 TradeSkillMaster를 활성화하세요.",
        statusDegraded = "인터페이스 오류로 경매 창 표시가 일시 중지되었습니다. 애드온 업데이트 후 UI를 다시 불러오세요.",
        monthDay = "%d월 %d일",
    },
    zhCN = {
        sourceCraft = "LastCost：制作", sourceVendor = "LastCost：商人处购买", sourceAuction = "LastCost：拍卖行购买",
        age = "%d天前", unit = "/件", saleSuffix = "：",
        saleProfit = "利润：", quantity = "/ %d件",
        profit = "利润",
        shiftDetails = "按住 Shift 显示详情", shiftHint = "Shift - 详情",
        pricePriority = "首选价格来源",
        pricePriorityHint = "首选插件没有该物品的价格时，LastCost 会查询另一个插件。未启用 Auctionator 或 TradeSkillMaster 时，依然会记录商人和拍卖行购买并显示已保存的成本。制作成本记录和市场价格查询将停用。",
        tsmUI = "在 TradeSkillMaster 拍卖窗口中显示",
        tsmUIHint = "在 TradeSkillMaster 出售表单中显示已保存的成本和利润，并在背包列表中显示标记。",
        statusInactive = "商人和拍卖行购买仍会记录，已保存的成本仍会显示。请启用 Auctionator 或 TradeSkillMaster 以记录制作成本并显示市场价格。",
        statusDegraded = "由于界面错误，拍卖窗口已暂停显示估算结果。更新插件后请重新加载界面。",
        monthDay = "%d月%d日",
    },
    zhTW = {
        sourceCraft = "LastCost：製作", sourceVendor = "LastCost：向商人購買", sourceAuction = "LastCost：拍賣場購買",
        age = "%d天前", unit = "/件", saleSuffix = "：",
        saleProfit = "利潤：", quantity = "/ %d件",
        profit = "利潤",
        shiftDetails = "按住 Shift 顯示詳情", shiftHint = "Shift - 詳情",
        pricePriority = "優先使用的價格來源",
        pricePriorityHint = "優先使用的插件沒有該物品的價格時，LastCost 會查詢另一個插件。未啟用 Auctionator 或 TradeSkillMaster 時，仍會記錄商人與拍賣場購買並顯示已儲存的成本。製作成本記錄和市場價格查詢將停用。",
        tsmUI = "在 TradeSkillMaster 拍賣視窗中顯示",
        tsmUIHint = "在 TradeSkillMaster 出售表單中顯示已儲存的成本和利潤，並在背包清單中顯示標記。",
        statusInactive = "商人與拍賣場購買仍會記錄，已儲存的成本仍會顯示。請啟用 Auctionator 或 TradeSkillMaster 以記錄製作成本並顯示市場價格。",
        statusDegraded = "由於介面錯誤，拍賣視窗已暫停顯示估算結果。更新插件後請重新載入介面。",
        monthDay = "%d月%d日",
    },
}
locales.esMX = {
    sourceCraft = locales.esES.sourceCraft, sourceVendor = locales.esES.sourceVendor, sourceAuction = locales.esES.sourceAuction,
    age = locales.esES.age, unit = locales.esES.unit,
    saleProfit = "Ganancia:", quantity = locales.esES.quantity, single = locales.esES.single,
    profit = "Ganancia",
    shiftDetails = locales.esES.shiftDetails, shiftHint = locales.esES.shiftHint,
    pricePriority = locales.esES.pricePriority,
    pricePriorityHint = "Si el accesorio preferido no tiene precio para el objeto, LastCost consulta el otro. Sin Auctionator o TradeSkillMaster, se siguen registrando las compras a comerciantes y en subasta y se muestran los costos guardados. Se desactivan el registro de costos de fabricación y la consulta de precios de mercado.",
    tsmUI = locales.esES.tsmUI,
    tsmUIHint = "Muestra el costo y la ganancia en los formularios de venta y las marcas en la lista de objetos de las bolsas de TradeSkillMaster.",
    statusInactive = "Se siguen registrando las compras a comerciantes y en subasta y se muestran los costos guardados. Activa Auctionator o TradeSkillMaster para registrar los costos de fabricación y mostrar los precios de mercado.",
    statusDegraded = locales.esES.statusDegraded,
    months = locales.esES.months,
}
locales.ptPT = locales.ptBR

ns.Text = locales[GetLocale()] or locales.enUS

function ns.SourceLabel(source)
    if source == "vendor" then return ns.Text.sourceVendor end
    if source == "auction" then return ns.Text.sourceAuction end
    return ns.Text.sourceCraft
end

function ns.SaleSourceLabel(source)
    return ns.SourceLabel(source) .. (ns.Text.saleSuffix or ":")
end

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

function ns.AgeBadge(timestamp)
    if not validTimestamp(timestamp) then return nil end
    local days = math.max(0, math.floor((time() - timestamp) / 86400))
    return "(" .. string.format(ns.Text.age, days) .. ")"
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
