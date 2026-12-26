import QtQuick 2.14

// Rates and quotes for the cards of the second screen. Nothing is asked unless it is switched on in
// "Privacy" and something of it is chosen for the screen; the requests carry nothing about the device.
// Currencies and the key rate come from the Bank of Russia, shares, the index and gold from the Moscow
// Exchange (both over http: the firmware's certificates do not open their https), crypto from CoinGecko.
QtObject {
    id: market

    // id, name on the card
    readonly property var list: [["usd", qsTr("Dollar")], ["eur", qsTr("Euro")], ["cny", qsTr("Yuan")],
                                 ["rate", qsTr("Key rate")], ["imoex", qsTr("MOEX index")],
                                 ["SBER", qsTr("Sber")], ["GAZP", qsTr("Gazprom")], ["LKOH", qsTr("Lukoil")],
                                 ["YDEX", qsTr("Yandex")], ["T", qsTr("T-Bank")], ["ROSN", qsTr("Rosneft")],
                                 ["gold", qsTr("Gold, g")], ["btc", qsTr("Bitcoin $")], ["eth", qsTr("Ether $")]]
    property var quotes: ({}) // id -> [text, 1 up, -1 down, 0 the same]
    property var asked: ({})  // source -> when it was last asked

    function has(id) {
        return list.some(function (item) { return item[0] === id })
    }
    function name(id) {
        for (var i = 0; i < list.length; i++)
            if (list[i][0] === id)
                return list[i][1]
        return id
    }
    property bool preview: false // a gallery of the second screen is open
    onPreviewChanged: if (preview) refresh()
    // what the second screen shows now
    function wanted() {
        if (!mods.marketOn || (!preview && mods.secondLower !== 0 && mods.secondLower !== 3))
            return []
        var chosen = (mods.secondLower === 3 ? mods.marketCards : mods.secondCards).split(",")
        if (preview) // the carousel shows both kinds of cards
            chosen = mods.marketCards.split(",").concat(mods.secondCards.split(",")).filter(function (id, i, all) {
                return all.indexOf(id) === i
            })
        return chosen.filter(has)
    }

    function number(v) {
        var text = v >= 1000 ? Math.round(v).toString() : v >= 100 ? v.toFixed(1) : v.toFixed(2)
        return v >= 10000 ? text.slice(0, -3) + " " + text.slice(-3) : text
    }
    function put(id, value, change) {
        var copy = {}
        for (var key in quotes)
            copy[key] = quotes[key]
        copy[id] = [value, change > 0 ? 1 : change < 0 ? -1 : 0]
        quotes = copy
    }

    // asks a source unless it was asked less than "minutes" ago
    function ask(source, minutes, url, done, body) {
        var now = Date.now()
        if (asked[source] && now - asked[source] < minutes * 60000)
            return
        asked[source] = now
        var x = new XMLHttpRequest()
        x.onreadystatechange = function () {
            if (x.readyState !== XMLHttpRequest.DONE)
                return
            try {
                if (x.status !== 200)
                    throw x.status
                done(x.responseText)
            } catch (e) {
                asked[source] = now - (minutes - 1) * 60000 // try again in a minute
            }
        }
        x.open(body ? "POST" : "GET", url)
        if (body) {
            x.setRequestHeader("Content-Type", "text/xml; charset=utf-8")
            x.setRequestHeader("SOAPAction", "http://web.cbr.ru/KeyRateXML")
            x.send(body)
        } else {
            x.send()
        }
    }

    function day(d) {
        return ("0" + d.getDate()).slice(-2) + "/" + ("0" + (d.getMonth() + 1)).slice(-2) + "/" + d.getFullYear()
    }
    function currency(id, code) {
        var to = new Date(Date.now() + 86400000), from = new Date(Date.now() - 20 * 86400000)
        ask(id, 60, "http://www.cbr.ru/scripts/XML_dynamic.asp?date_req1=" + day(from) + "&date_req2=" + day(to)
                    + "&VAL_NM_RQ=" + code, function (text) {
            var found = text.match(/<VunitRate>[^<]+/g).map(function (s) {
                return parseFloat(s.slice(11).replace(",", "."))
            })
            var last = found[found.length - 1]
            put(id, number(last), found.length > 1 ? last - found[found.length - 2] : 0)
        })
    }
    function keyRate() {
        var to = new Date().toISOString().slice(0, 10), from = new Date(Date.now() - 90 * 86400000).toISOString().slice(0, 10)
        ask("rate", 60, "http://www.cbr.ru/DailyInfoWebServ/DailyInfo.asmx", function (text) {
            var rows = text.match(/<DT>[^<]+<\/DT>\s*<Rate>[^<]+/g).sort()
            var last = parseFloat(rows[rows.length - 1].split("<Rate>")[1])
            put("rate", last + "%", 0)
        }, '<?xml version="1.0" encoding="utf-8"?><soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">'
           + '<soap:Body><KeyRateXML xmlns="http://web.cbr.ru/"><fromDate>' + from + 'T00:00:00</fromDate><ToDate>'
           + to + 'T00:00:00</ToDate></KeyRateXML></soap:Body></soap:Envelope>')
    }
    // the exchange's table of one market: its last price, or the previous day's while there is none
    function exchange(source, url, idOf) {
        ask(source, 10, url + (url.indexOf("?") < 0 ? "?" : "&") + "iss.meta=off&iss.only=marketdata,securities"
                      + "&marketdata.columns=SECID,LAST,LASTTOPREVPRICE&securities.columns=SECID,PREVPRICE",
            function (text) {
                var reply = JSON.parse(text), before = {}
                reply.securities.data.forEach(function (row) { before[row[0]] = row[1] })
                reply.marketdata.data.forEach(function (row) {
                    var price = row[1] !== null ? row[1] : before[row[0]]
                    if (price)
                        put(idOf(row[0]), number(price), row[2] || 0)
                })
            })
    }

    function refresh() {
        var ids = wanted()
        function any(some) {
            return some.some(function (id) { return ids.indexOf(id) >= 0 })
        }
        if (any(["usd"]))
            currency("usd", "R01235")
        if (any(["eur"]))
            currency("eur", "R01239")
        if (any(["cny"]))
            currency("cny", "R01375")
        if (any(["rate"]))
            keyRate()
        if (any(["imoex"]))
            ask("imoex", 10, "http://iss.moex.com/iss/engines/stock/markets/index/securities/IMOEX.json?iss.meta=off"
                            + "&iss.only=marketdata&marketdata.columns=SECID,CURRENTVALUE,LASTCHANGEPRC",
                function (text) {
                    var row = JSON.parse(text).marketdata.data[0]
                    put("imoex", number(row[1]), row[2] || 0)
                })
        if (any(["SBER", "GAZP", "LKOH", "YDEX", "T", "ROSN"]))
            exchange("shares", "http://iss.moex.com/iss/engines/stock/markets/shares/boards/TQBR/securities.json"
                               + "?securities=SBER,GAZP,LKOH,YDEX,T,ROSN", function (code) { return code })
        if (any(["gold"]))
            exchange("gold", "http://iss.moex.com/iss/engines/currency/markets/selt/boards/CETS/securities/GLDRUB_TOM.json",
                     function () { return "gold" })
        if (any(["btc", "eth"]))
            ask("crypto", 10, "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin,ethereum&vs_currencies=usd"
                             + "&include_24hr_change=true", function (text) {
                var reply = JSON.parse(text)
                put("btc", number(reply.bitcoin.usd), reply.bitcoin.usd_24h_change)
                put("eth", number(reply.ethereum.usd), reply.ethereum.usd_24h_change)
            })
    }

    property Timer timer: Timer {
        interval: 60000
        running: mods.marketOn
        repeat: true
        triggeredOnStart: true
        onTriggered: market.refresh()
    }
    property Connections settings: Connections {
        target: mods
        onSecondLowerChanged: market.refresh()
        onSecondCardsChanged: market.refresh()
        onMarketCardsChanged: market.refresh()
    }
}
