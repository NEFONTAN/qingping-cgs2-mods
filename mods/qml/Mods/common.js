.pragma library

// "07:05" for 425 minutes after midnight
function clock(minutes) {
    var h = Math.floor(minutes / 60), m = minutes % 60
    return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m
}

// is the minute of the day within from..to, a range that may pass midnight
function inside(minute, from, to) {
    return from < to ? minute >= from && minute < to : from > to && (minute >= from || minute < to)
}

// the two darkest grade colours, made light enough for text on black
function readable(grade) {
    if (Qt.colorEqual(grade, "#7e0023"))
        return "#ff4d6a"
    if (Qt.colorEqual(grade, "#cc0065"))
        return "#ff3d93"
    return grade
}
