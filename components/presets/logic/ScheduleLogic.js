.pragma library

// Day and night: which of the two presets an hour belongs to. Times are "HH:MM", minutes count from midnight.

function parseTime(text) {
    const parts = /^([01]?[0-9]|2[0-3]):([0-5][0-9])$/.exec(String(text).trim());
    return parts === null ? -1 : Number(parts[1]) * 60 + Number(parts[2]);
}

function slotAt(now, day, night) {
    if (day < 0 || night < 0 || day === night)
        return "";
    const isDay = day < night ? now >= day && now < night : now >= day || now < night;
    return isDay ? "day" : "night";
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { parseTime, slotAt };
