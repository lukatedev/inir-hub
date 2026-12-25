.pragma library

// The snapshots inir takes before each import or restore, as `inir look history --json` lists them (newest first, n = 1).

// The entries of the JSON text, or null when it is not a list. Entries without a usable n or file are left out.
function parseHistory(text) {
    var list;
    try {
        list = JSON.parse(String(text));
    } catch (error) {
        return null;
    }
    if (!Array.isArray(list))
        return null;
    return list.filter(function (e) {
        return e !== null && typeof e === "object" && typeof e.n === "number" && e.n % 1 === 0 && e.n > 0
            && typeof e.file === "string" && e.file !== "";
    }).map(function (e) {
        return {
            n: e.n, file: e.file,
            made: typeof e.made === "string" ? e.made : "",
            why: typeof e.why === "string" ? e.why : "",
            family: typeof e.family === "string" ? e.family : "",
            wallpaper: typeof e.wallpaper === "string" ? e.wallpaper : ""
        };
    }).sort(function (a, b) { return a.n - b.n; });
}

// What a snapshot was taken before: { kind: "apply" (a preset applied by Presets), "import", "restore" or "other", detail }.
function reason(why) {
    var text = String(why).trim();
    var m = /^before importing (.+)$/.exec(text);
    if (m !== null)
        return /^apply-[0-9]+\.look\.json$/.test(m[1]) ? { kind: "apply", detail: "" } : { kind: "import", detail: m[1] };
    m = /^before restoring (.+)$/.exec(text);
    if (m !== null)
        return { kind: "restore", detail: m[1] };
    return { kind: "other", detail: text };
}

// The n of the snapshot taken before importing the file named name (the last apply), or -1.
function beforeImport(list, name) {
    if (typeof name !== "string" || name === "")
        return -1;
    for (var i = 0; i < list.length; i += 1) {
        if (list[i].why === "before importing " + name)
            return list[i].n;
    }
    return -1;
}

// The n a snapshot file has now (every import or restore adds a snapshot and moves the others down), or -1.
function numberOf(list, file) {
    for (var i = 0; i < list.length; i += 1) {
        if (list[i].file === file)
            return list[i].n;
    }
    return -1;
}

if (typeof module !== "undefined" && module.exports)
    module.exports = { parseHistory, reason, beforeImport, numberOf };
