.pragma library

// Markdown edits for the rich editor. The editor marks the caret with A and the end of a selection with B (private-use
// characters it inserts into the document), reads the Markdown Qt writes, hands it to one of these functions and loads
// the result again. Nothing here touches Qt: every function takes and returns strings.

var A = "\uE000";
var B = "\uE001";
var TOGGLES = { ul: true, ol: true, task: true, code: true, quote: true };
// A thematic break ("---", "- - -", "***"): Qt reads it as a horizontal rule and writes it as "- - -".
var RULE = /^ {0,3}([-*_])(?: *\1){2,} *$/;
var NBSP = "\u00A0";

function strip(s) { return s.split(A).join("").split(B).join(""); }

function kindOf(line) {
    var s = strip(line);
    var m = /^(#{1,6}) /.exec(s);
    if (m) return "h" + Math.min(3, m[1].length);
    if (RULE.test(s)) return "hr";
    if (/^> ?/.test(s)) return "quote";
    if (/^[-*+] \[[ xX]\] ?/.test(s)) return "task";
    if (/^[-*+] /.test(s)) return "ul";
    if (/^\d+[.)] /.test(s)) return "ol";
    return "p";
}

function bodyOf(line) {
    return line.replace(/^(#{1,6} |[-*+] \[[ xX]\] |[-*+] |\d+[.)] +|> ?)/, "");
}

// Lines to units: a fenced block is one unit, a blank line separates and is dropped, an indented line continues.
function parseUnits(lines) {
    var units = [];
    for (var i = 0; i < lines.length; i++) {
        var l = lines[i];
        if (/^\s*(```|~~~)/.test(l)) {
            var inner = [];
            i++;
            while (i < lines.length && !/^\s*(```|~~~)\s*$/.test(lines[i])) inner.push(lines[i++]);
            units.push({ t: "fence", inner: inner });
        } else if (l.trim() === "") {
            continue;
        } else {
            units.push({ t: "line", line: l, cont: /^\s+\S/.test(l) && units.length > 0 });
        }
    }
    return units;
}

function unitText(u) { return u.t === "fence" ? u.inner.join("\n") : u.line; }
function unitKind(u) { return u.t === "fence" ? "code" : kindOf(u.line); }
function sameList(a, b) {
    return (a === "ol" && b === "ol") || ((a === "ul" || a === "task") && (b === "ul" || b === "task"));
}

function join(units) {
    var out = [];
    var prev = "";
    units.forEach(function (u) {
        var k = unitKind(u);
        if (out.length > 0 && !u.cont && !sameList(prev, k)) out.push("");
        if (u.t === "fence") out.push.apply(out, ["```"].concat(u.inner, ["```"]));
        else out.push(u.line);
        prev = k;
    });
    return out.join("\n");
}

function indexOfMark(units, ch) {
    for (var i = 0; i < units.length; i++) if (unitText(units[i]).indexOf(ch) >= 0) return i;
    return -1;
}

// A block marker the person typed as text ("### 1" before the shortcut ran, or pasted), which Qt writes escaped.
var TYPED_MARK = /^(?:\\#{1,6}|\\[-*+]|\d{1,9}\\[.)]|\\\[ ?\\?\])(?: |$)/;

function convert(line, target, typed) {
    var body = bodyOf(line);
    if (typed && target !== "p") body = body.replace(TYPED_MARK, "");
    var checked = /^[-*+] \[[xX]\]/.test(strip(line));
    switch (target) {
    case "h1": return "# " + body;
    case "h2": return "## " + body;
    case "h3": return "### " + body;
    case "ul": return "- " + body;
    case "ol": return "1. " + body;
    case "quote": return "> " + body;
    case "task": return "- [" + (checked ? "x" : " ") + "] " + body;
    default: return body;
    }
}

// Give the blocks from the caret (A) to the end of the selection (B) a kind: p, h1-h3, ul, ol, task or code.
// Asking for a list or code kind the whole selection already has turns it back into paragraphs.
function setBlock(md, kind) {
    var units = parseUnits(md.split("\n"));
    var a = indexOfMark(units, A);
    if (a < 0) return md;
    var b = Math.max(a, indexOfMark(units, B));
    var sel = units.slice(a, b + 1);
    var target = TOGGLES[kind] && sel.every(function (u) { return unitKind(u) === kind; }) ? "p" : kind;
    // Code holds text as it is and Markdown holds it escaped: text crossing between them is converted.
    var made;
    if (target === "code") {
        var inner = [];
        sel.forEach(function (u) { if (u.t === "fence") inner.push.apply(inner, u.inner); else inner.push(plainOf(bodyOf(u.line))); });
        made = [{ t: "fence", inner: inner }];
    } else {
        made = [];
        sel.forEach(function (u) {
            var lines = u.t === "fence" ? u.inner.map(literalOf) : [u.line];
            lines.forEach(function (l) { made.push({ t: "line", line: convert(l, target, u.t !== "fence"), cont: false }); });
        });
    }
    return join(units.slice(0, a).concat(made, units.slice(b + 1)));
}

// A horizontal rule after the block that holds the caret (A), and the caret on a new paragraph after it.
function insertRule(md) {
    var units = parseUnits(md.split("\n"));
    var i = indexOfMark(units, A);
    if (i < 0) return md;
    var u = units[i];
    var rest = u.t === "fence" ? { t: "fence", inner: u.inner.map(strip) } : { t: "line", line: strip(u.line), cont: u.cont };
    var made = (u.t === "line" && strip(u.line).trim() === "" ? [] : [rest]).concat([{ t: "line", line: "- - -", cont: false }, { t: "line", line: A, cont: false }]);
    return join(units.slice(0, i).concat(made, units.slice(i + 1)));
}

// Qt drops a rule that ends the document when it reads it: such a file is loaded with a paragraph of one no-break
// space after the rule, which fromEditor takes off again.
function endsWithRule(md) {
    var lines = md.replace(/\s+$/, "").split("\n");
    var last = lines[lines.length - 1];
    if (!RULE.test(last)) return false;
    var prev = lines.length > 1 ? lines[lines.length - 2] : "";
    // "---" under a line of text underlines it as a heading.
    return prev.trim() === "" || /[ *_]/.test(last.trim());
}

// What Enter does when the plain editor would do the wrong thing, or null to leave it to the editor.
function enterEdit(md) {
    var units = parseUnits(md.split("\n"));
    var i = indexOfMark(units, A);
    if (i < 0) return null;
    var u = units[i];
    var made;
    if (u.t === "fence") {
        var j = u.inner.indexOf(A);
        if (j < 0) return null;
        made = [];
        if (j > 0) made.push({ t: "fence", inner: u.inner.slice(0, j) });
        made.push({ t: "line", line: A, cont: false });
        if (j < u.inner.length - 1) made.push({ t: "fence", inner: u.inner.slice(j + 1) });
    } else {
        var k = kindOf(u.line);
        if (k === "p" || k === "quote" || k === "hr") return null;
        var body = bodyOf(u.line);
        var prefix = u.line.slice(0, u.line.length - body.length);
        var at = body.indexOf(A);
        var before = body.slice(0, at);
        var after = body.slice(at + 1);
        if (k !== "ul" && k !== "ol" && k !== "task") {
            made = [{ t: "line", line: prefix + before, cont: false }, { t: "line", line: A + after, cont: false }];
        } else if (strip(body) === "") {
            made = [{ t: "line", line: A, cont: false }];
        } else {
            var next = k === "task" ? "- [ ] " : k === "ol" ? "1. " : prefix;
            made = [{ t: "line", line: prefix + before, cont: false }, { t: "line", line: next + A + after, cont: false }];
        }
    }
    return join(units.slice(0, i).concat(made, units.slice(i + 1)));
}

// Inline code or a link around what lies between A and B (one line). A link with an empty url removes the link.
function wrapInline(md, kind, url) {
    var ia = md.indexOf(A);
    var ib = md.indexOf(B);
    if (ia < 0 || ib < ia) return md;
    var pre = md.slice(0, ia);
    var mid = md.slice(ia + 1, ib);
    var post = md.slice(ib + 1);
    if (mid.indexOf("\n") >= 0) return md;
    // The span of a pattern (a code span, a link) the markers touch, replaced by what make says; null when there is none.
    var span = function (re, make) {
        var hit;
        while ((hit = re.exec(md))) {
            if (hit.index > ib || hit.index + hit[0].length < ia) continue;
            return md.slice(0, hit.index) + make(hit) + md.slice(hit.index + hit[0].length);
        }
        return null;
    };
    if (kind === "code") {
        var off = span(/`([^`]*)`/g, function (h) { return literalOf(h[1]); });
        return off !== null ? off : pre + "`" + A + plainOf(mid).replace(/`/g, "") + B + "`" + post;
    }
    var moved = span(/\[([^\]]*)\]\(([^)]*)\)/g, function (h) { return url ? "[" + h[1] + "](" + url + ")" : h[1]; });
    if (moved !== null) return moved;
    if (!url) return md;
    return pre + "[" + A + (mid || url) + B + "](" + url + ")" + post;
}

// What was typed before the caret (up to five characters, "\u2029" between blocks) as a Markdown shortcut: a block kind
// and how many characters to delete, or null. atStart says the window begins at the start of the document.
function shortcutOf(window, atStart) {
    var m = /\u2029(#{1,3}|[-*]|1\.|\[ ?\]) $/.exec((atStart ? "\u2029" : "") + window);
    if (!m) return null;
    var t = m[1];
    var kind = t[0] === "#" ? "h" + t.length : t === "1." ? "ol" : t[0] === "[" ? "task" : "ul";
    return { kind: kind, length: t.length + 1 };
}

// Text from the start of the block to the caret is exactly a code fence typed by hand.
function fenceTyped(blockBefore) { return blockBefore === "```"; }

// Markdown and Qt. Qt's writer escapes more than Markdown needs (every backslash, a leading "#", "<", "!"), also inside
// code spans, which its reader (like Markdown) takes literally, so a backslash there doubled on every save. Its reader
// drops raw HTML.
// toEditor prepares a file for Qt and fromEditor turns what Qt writes back into the file, so typed text lands as typed
// and a file saved again and again stays the same.
var PUNCT = "!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~";

function runAt(s, i) { var n = 0; while (s[i + n] === "`") n++; return n; }
function closeOf(s, from, n) {
    for (var j = from; j < s.length; j += Math.max(1, runAt(s, j))) if (s[j] === "`" && runAt(s, j) === n) return j;
    return -1;
}
// A line in pieces: the text outside code spans through text(), the content of each span through code().
function mapLine(line, text, code) {
    var out = "", rest = "", i = 0;
    while (i < line.length) {
        var c = line[i];
        if (c === "\\") { rest += line.substr(i, 2); i += 2; continue; }
        if (c !== "`") { rest += c; i++; continue; }
        var n = runAt(line, i);
        var end = closeOf(line, i + n, n);
        if (end < 0) { rest += line.substr(i, n); i += n; continue; }
        out += text(rest) + line.substr(i, n) + code(line.slice(i + n, end)) + line.substr(end, n);
        rest = "";
        i = end + n;
    }
    return out + text(rest);
}
// Every line outside fenced code through lead() and then mapLine. A closing fence is indented as its opening one.
function mapText(md, lead, text, code) {
    var fence = null;
    return md.split("\n").map(function (line) {
        var f = /^( {0,3})(`{3,}|~{3,})/.exec(line);
        if (fence) {
            if (!f || f[2][0] !== fence[2][0] || f[2].length < fence[2].length || !/^\s*[`~]+\s*$/.test(line)) return line;
            var indent = fence[1];
            fence = null;
            return indent + line.replace(/^ */, "");
        }
        if (f) { fence = f; return line; }
        return mapLine(lead(line), text, code);
    }).join("\n");
}
function same(s) { return s; }

// A file for Qt: "<" stays text, so no HTML is read and none is lost.
function toEditor(md) {
    return mapText(endsWithRule(md) ? md.replace(/\s+$/, "") + "\n\n" + NBSP : md, same,
        function (s) { return s.replace(/\\[\s\S]|</g, function (m) { return m === "<" ? "\\<" : m; }); },
        same);
}

// What Qt writes, as the file: escapes Markdown does not need are dropped, code spans hold their text as it is.
function fromEditor(md) {
    var held = /\n\u00A0[ \t\u00A0]*\n*$/.exec(md);
    if (held && endsWithRule(md.slice(0, held.index))) md = md.slice(0, held.index) + "\n";
    // Text typed into that paragraph keeps no trace of the space.
    md = md.replace(/((?:^|\n) {0,3}([-*_])(?: *\2){2,} *\n\n?(?:> ?|#{1,6} |[-*+] (?:\[[ xX]\] )?|\d{1,9}[.)] +)?)\u00A0+/g, "$1");
    return mapText(md,
        function (line) { return line.replace(/^((?: {0,3}(?:#{1,6} |[-*+] (?:\[[ xX]\] )?|\d{1,9}[.)] +|> ?))*)\\#(?=#{0,5}[^#\s\\])/, "$1#"); },
        function (s) {
            var out = "";
            for (var i = 0; i < s.length; i++) {
                var c = s[i], d = s[i + 1] || "", e = s[i + 2] || "";
                if (c !== "\\" || d === "") { out += c; continue; }
                var drop = d === "<" || (d === "!" && e !== "[") || (d === "\\" && e !== "" && PUNCT.indexOf(e) < 0);
                out += drop ? d : c + d;
                i++;
            }
            return out;
        },
        function (s) { return s.replace(/\\([\s\S])/g, "$1"); });
}

// The text of inline Markdown, for code: escapes and the marks around bold, italic and strikeout taken out.
function plainOf(md) {
    var s = md.replace(/\\([!-\/:-@[-`{-~])/g, function (m, ch) { return String.fromCharCode(0xF000 + ch.charCodeAt(0)); });
    for (var i = 0; i < 3; i++) s = s.replace(/(\*\*|~~|\*)(?=\S)([\s\S]*?\S)\1/g, "$2");
    return s.replace(/[\uF000-\uF07F]/g, function (c) { return String.fromCharCode(c.charCodeAt(0) - 0xF000); });
}

// Text as inline Markdown that reads back as the same text.
function literalOf(text) {
    return text.replace(/^\s+/, "").replace(/[\\`*_[\]<>#+\-.!|~&]/g, "\\$&");
}
