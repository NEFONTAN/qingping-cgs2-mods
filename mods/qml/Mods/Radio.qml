import QtQuick 2.14
import "common.js" as Common

// Internet radio as the screens see it. The playing is done by radio.sh on the device: it is asked through
// /tmp/qp_radio.ini, answers in /tmp/qp_radio_status, and its meter writes how loud the sound is to
// /tmp/qp_radio_levels. It never starts by itself: a tap, three claps, or the timer that had stopped it. An alarm stops it.
Item {
    id: radio

    // the stations the radio comes with: name, its two colours, MP3 stream (the device has no decoder for
    // AAC) over plain http, which mpg123 opens by itself
    readonly property var builtIn: [
        ["Европа Плюс", "#FF5F6D", "#8E2DE2", "http://ep128server.streamr.ru:8030/ep128"],
        ["Русское Радио", "#F7971E", "#D32F2F", "http://rusradio.hostingradio.ru/rusradio128.mp3"],
        ["Наше Радио", "#19C3A6", "#0B3D91", "http://nashe1.hostingradio.ru:80/nashe-128.mp3"],
        ["Ретро FM", "#F953C6", "#8B1360", "http://retroserver.streamr.ru:8043/retro128"],
        ["Дорожное радио", "#7BC943", "#1B5E20", "http://dorognoe.hostingradio.ru:8000/dorognoe"],
        ["Радио Шансон", "#D9A491", "#5D4037", "http://chanson.hostingradio.ru:8041/chanson128.mp3"],
        ["Радио Маяк", "#33A7D8", "#1A2980", "http://icecast.vgtrk.cdnvideo.ru/mayakfm_mp3_128kbps"],
        ["Комсомольская правда", "#F04A3E", "#5A1010", "http://kpradio.hostingradio.ru:8000/russia.radiokp128.mp3"],
        ["Инструментальный джаз", "#A86BC4", "#2A2440", "http://jfm1.hostingradio.ru:14536/ijstream.mp3"]]

    // a station is [name, stream]; the arrows step through the favourites
    readonly property var favourites: stored(mods.radioFavorites)
                                      || builtIn.map(function (one) { return [one[0], one[3]] })
    readonly property var current: stored(mods.radioLast) || favourites[0] || [builtIn[0][0], builtIn[0][3]]
    readonly property string name: current[0]
    readonly property var colours: coloursOf(current)
    readonly property color colour: colours[0]
    property bool playing: false

    property string answer: "off" // radio.sh's word
    readonly property bool sounding: playing && answer.indexOf("play") === 0
    readonly property string stateText: !playing ? qsTr("Stopped")
                                        : sounding ? qsTr("On air")
                                        : answer === "error" ? qsTr("The station does not answer")
                                        : qsTr("Connecting...")

    // the bars: twelve bands 0..1, read only while a screen draws them
    property bool pageShown: false
    property bool islandShown: false
    property var levels: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    readonly property string url: playing && mods.radioOn ? current[1] : ""
    readonly property int volume: mods.radioVolume

    function stored(text) {
        try {
            return text ? JSON.parse(text) : null
        } catch (error) {
            return null
        }
    }
    // a station of a network the radio knows wears its colours, any other one of theirs by its name
    function coloursOf(station) {
        var low = station[0].toLowerCase(), sum = 0
        for (var i = 0; i < builtIn.length; i++)
            if (builtIn[i][3] === station[1] || low.indexOf(builtIn[i][0].toLowerCase()) === 0)
                return [builtIn[i][1], builtIn[i][2]]
        for (var k = 0; k < low.length; k++)
            sum += low.charCodeAt(k)
        return [builtIn[sum % builtIn.length][1], builtIn[sum % builtIn.length][2]]
    }
    function place(list, station) {
        for (var i = 0; i < list.length; i++)
            if (list[i][1] === station[1])
                return i
        return -1
    }
    function isFavourite(station) {
        return place(favourites, station) >= 0
    }
    function star(station) {
        if (!mods.radioLast)
            mods.radioLast = JSON.stringify(current) // it stays on the screen whatever the list becomes
        var list = favourites.slice(), i = place(list, station)
        if (i >= 0)
            list.splice(i, 1)
        else
            list.push(station)
        mods.radioFavorites = JSON.stringify(list)
    }
    function toggle() {
        playing = !playing
    }
    // three claps. A loud radio in the night because of a noise is worse than no radio
    function clapped() {
        var d = new Date(), now = d.getHours() * 60 + d.getMinutes()
        // 0181 has a quiet period of its own, and there the screens set that one
        var period = typeof overLimitManager !== "undefined" ? overLimitManager.noSoundTimer : undefined
        var quiet = period !== undefined ? period.enabled && Common.inside(now, period.startMinutes, period.endMinutes)
                                         : mods.quietEnabled && Common.inside(now, mods.quietFrom, mods.quietTo)
        if (playing || !quiet)
            toggle()
    }
    function select(station) {
        mods.radioLast = JSON.stringify(station)
        playing = true
    }
    function step(by) {
        var n = favourites.length, i = place(favourites, current)
        if (n)
            select(favourites[i < 0 ? (by > 0 ? 0 : n - 1) : (i + by + n) % n])
    }

    // every MP3 station of the country from radio-browser.info, most liked first. The whole country is asked
    // for, so the request tells nothing about where we are.
    property var catalogue: []
    property string catalogueState: "" // "", "wait", "ready" or "error"
    // the filter of the catalogue: a genre ("" all of them, "local" those of the weather's town) and what
    // comes first
    property string genre: ""
    property string order: "likes" // "likes", "popular" or "name"
    readonly property var genres: [["pop", qsTr("Pop")], ["rock", qsTr("Rock")],
        ["news", qsTr("News")], ["retro", qsTr("Retro")], ["dance", qsTr("Dance")], ["calm", qsTr("Calm")],
        ["chanson", qsTr("Chanson")], ["jazz", qsTr("Jazz")]]
    readonly property var orders: [["likes", qsTr("By likes")], ["popular", qsTr("Popular")],
                                   ["name", qsTr("By name")]]
    readonly property string filterText: (genre === "" ? qsTr("All genres") : genre === "local" ? qsTr("Local")
                                          : titleOf(genres, genre)) + " · " + titleOf(orders, order).toLowerCase()
    // the words the catalogue's stations name a genre by
    readonly property var words: ({
        "pop": ["pop", "поп"], "rock": ["rock", "рок"], "news": ["news", "talk", "новости", "разговор"],
        "retro": ["retro", "ретро", "oldies", "nostalg"], "dance": ["dance", "house", "танц", "electro", "trance"],
        "calm": ["chill", "lounge", "relax", "ambient"], "chanson": ["chanson", "шансон"],
        "jazz": ["jazz", "джаз", "blues"]})
    property var members: ({}) // genre -> {stream: true}, asked for when first chosen
    property var clicked: null // stream -> its place by popularity
    property var nearby: ({})  // the streams of the town
    property bool failed: false // a part of the filter did not come
    readonly property bool sorting: genre !== "" && genre !== "local" && !members[genre]
                                    || order === "popular" && !clicked
    readonly property var found: pick(catalogue, genre, order, members, clicked)

    function titleOf(pairs, key) {
        for (var i = 0; i < pairs.length; i++)
            if (pairs[i][0] === key)
                return pairs[i][1]
        return ""
    }
    function pick(list, kind, first, known, places) {
        var has = kind === "local" ? nearby : known[kind] || {}
        var out = kind ? list.filter(function (one) { return has[one[1]] === true }) : list.slice()
        if (first === "name") // Russian names first, not the digits and brackets
            out.sort(function (a, b) { return foreign(a) - foreign(b) || a[0].localeCompare(b[0]) })
        else if (first === "popular" && places)
            out.sort(function (a, b) { return rank(places, a) - rank(places, b) })
        return out
    }
    function foreign(station) {
        return /^[а-яё]/i.test(station[0]) ? 0 : 1
    }
    function rank(places, station) {
        var at = places[station[1]]
        return at === undefined ? 1000000 : at
    }
    function choose(kind, first) {
        genre = kind
        order = first
        fill()
    }
    // fetches what the list on the screen still lacks
    function fill() {
        failed = false
        if (catalogueState !== "ready") {
            load()
            return
        }
        if (genre && genre !== "local" && !members[genre])
            askGenre(genre)
        if (order === "popular" && !clicked)
            askClicks()
    }

    function put(file, text) {
        var request = new XMLHttpRequest()
        request.open("PUT", "file:///tmp/" + file)
        request.send(text)
    }
    // the catalogue is asked one question at a time: radio.sh fetches the answer (only it can get past a
    // provider that cuts a long one) into /tmp/qp_radio_list and ends it with "#END <the question>"
    property var waiting: [] // [question, what to do with the answer ("" none came)]
    function ask(question, done) {
        for (var i = 0; i < waiting.length; i++)
            if (waiting[i][0] === question)
                return
        waiting = waiting.concat([[question, done]])
        if (waiting.length === 1)
            send()
    }
    function send() {
        put("qp_radio_list", "") // an earlier answer is no answer
        put("qp_radio.want", waiting[0][0])
    }
    function answered(question, text) {
        if (!waiting.length || waiting[0][0] !== question)
            return
        var done = waiting[0][1]
        waiting = waiting.slice(1)
        if (waiting.length)
            send()
        done(text)
    }
    Timer {
        property int looks: 0
        interval: 300
        running: radio.waiting.length > 0
        repeat: true
        onTriggered: {
            var question = radio.waiting[0][0]
            if (++looks > 100) { // half a minute
                looks = 0
                radio.answered(question, "")
                return
            }
            radio.read("qp_radio_list", function (text) {
                if (text.indexOf("#END " + question + "\n") >= 0) {
                    looks = 0
                    radio.answered(question, text)
                }
            })
        }
    }
    function load() {
        if (!mods.radioOn || catalogueState === "wait" || catalogueState === "ready")
            return
        catalogueState = "wait"
        ask("order=votes&reverse=true", got)
    }
    function addresses(text) {
        return text.split("\n").map(function (line) { return line.trim() })
                   .filter(function (line) { return /^http:\/\/[^\s"]+$/.test(line) && onInternet(line) })
    }
    // an address from the catalogue must not point the player back into the home network
    function onInternet(address) {
        var host = address.slice(7).split(/[\/?#]/)[0].split("@").pop().split(":")[0].toLowerCase()
        return host.indexOf(".") > 0
               && !/^(localhost$|0\.|10\.|127\.|169\.254\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|\[)/.test(host)
    }
    function askGenre(kind) {
        var left = words[kind].length, streams = {}, any = false
        words[kind].forEach(function (word) {
            ask("order=clickcount&reverse=true&tag=" + encodeURIComponent(word), function (text) {
                var found = addresses(text)
                any = any || text !== "" && (found.length > 0 || text.indexOf("#FAILED") < 0)
                found.forEach(function (line) { streams[line] = true })
                if (--left > 0)
                    return
                if (!any) {
                    radio.failed = true
                    return
                }
                var all = {}
                for (var key in radio.members)
                    all[key] = radio.members[key]
                all[kind] = streams
                radio.members = all
            })
        })
    }
    function askClicks() {
        ask("order=clickcount&reverse=true", function (text) {
            var found = addresses(text), places = {}
            if (!found.length) {
                radio.failed = true
                return
            }
            found.forEach(function (line, at) { places[line] = at })
            radio.clicked = places
        })
    }
    // the weather names the town in Latin letters ("Kazan"), the catalogue mostly in Russian ones: both are
    // compared in Latin, with the endings spelled one way
    function latin(text) {
        var russian = "абвгдежзийклмнопрстуфхцчшщъыьэюяё", low = text.toLowerCase(), out = ""
        var letters = ["a", "b", "v", "g", "d", "e", "zh", "z", "i", "y", "k", "l", "m", "n", "o", "p", "r", "s",
                       "t", "u", "f", "kh", "ts", "ch", "sh", "shch", "", "y", "", "e", "yu", "ya", "e"]
        for (var i = 0; i < low.length; i++) {
            var at = russian.indexOf(low.charAt(i))
            out += at < 0 ? low.charAt(i) : letters[at]
        }
        return out.replace(/ye|yo/g, "e").replace(/iy|yy/g, "y").replace(/'/g, "")
    }
    function townName() {
        var town = latin(String(locationController.cityName)).split("-on-")[0] // Rostov-on-Don
        var other = {"moscow": "moskva", "saint petersburg": "peterburg", "st. petersburg": "peterburg"}
        return other[town] || town
    }
    // the list is strangers' text: only a plain http address goes on to the player, and playlists do not
    function got(text) {
        var lines = text.split("\n"), all = [], near = [], seen = {}, title = ""
        var town = townName()
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line.indexOf("#EXTINF") === 0) {
                title = line.slice(line.indexOf(",") + 1).replace(/[<>]/g, "").replace(/\s+/g, " ").trim().slice(0, 60)
            } else if (title && /^http:\/\/[^\s"]+$/.test(line) && onInternet(line) && !/\.(m3u8?|pls|xspf|asx)(\?.*)?$/i.test(line)) {
                var low = title.toLowerCase()
                if (!seen["n " + low] && !seen["u " + line]) {
                    all.push([title, line])
                    if (town.length > 2 && latin(title).indexOf(town) >= 0)
                        near.push([title, line])
                    seen["n " + low] = seen["u " + line] = true
                }
                title = ""
            }
        }
        var here = {}
        near.forEach(function (one) { here[one[1]] = true })
        nearby = here
        catalogue = all
        catalogueState = catalogue.length ? "ready" : "error"
        if (catalogue.length)
            fill()
        // favourites nobody has touched yet get the town's stations too
        if (!mods.radioFavorites && near.length) {
            var list = favourites.slice()
            for (var k = 0; k < near.length && k < 5; k++)
                if (place(list, near[k]) < 0)
                    list.push(near[k])
            mods.radioFavorites = JSON.stringify(list)
        }
    }

    function tell() {
        put("qp_radio.ini", "url=" + url + "\nvolume=" + volume + "\n")
    }
    onUrlChanged: {
        answer = url ? "wait" : "off"
        levels = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        tell()
    }
    onVolumeChanged: tell()
    Component.onCompleted: tell() // silence after a restart. run.sh takes this file as the sign the screens came up

    function read(file, done) {
        var request = new XMLHttpRequest()
        request.onreadystatechange = function () {
            if (request.readyState === XMLHttpRequest.DONE && request.responseText)
                done(request.responseText)
        }
        request.open("GET", "file:///tmp/" + file)
        request.send()
    }
    Timer {
        interval: 300
        running: radio.playing
        repeat: true
        onTriggered: radio.read("qp_radio_status", function (text) {
            if (radio.playing)
                radio.answer = text.trim()
        })
    }
    Timer {
        interval: 125 // eight pictures a second look as lively as twenty and draw far less
        running: radio.sounding && (radio.pageShown || radio.islandShown) && screenManager.isScreenOn
        repeat: true
        onTriggered: radio.read("qp_radio_levels", function (text) {
            var bands = text.trim().split(" "), next = []
            for (var i = 0; i < 12; i++)
                next.push(radio.levels[i] * 0.35 + 0.65 * Math.min(100, Number(bands[i]) || 0) / 100)
            radio.levels = next
        })
    }

    Connections {
        target: global
        onTriggerAlarm: radio.playing = false
    }
    Connections {
        target: mods
        onRadioOnChanged: if (!mods.radioOn) radio.playing = false
    }
}
