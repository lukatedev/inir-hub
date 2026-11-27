import QtQuick
import QtTest
import "../editor"

// What is typed lands in the file as typed, and a file saved and opened again and again stays the same.
TestCase {
    id: tc
    name: "MarkdownRoundTrip"
    width: 520
    height: 400
    visible: true
    when: windowShown

    RichEditor {
        id: ed
        width: 500
        height: 380
    }

    function fresh(md) {
        ed.rawMode = false;
        ed.load(md || "");
        ed.edit.forceActiveFocus();
        ed.edit.cursorPosition = ed.edit.length;
        wait(20);
    }
    // Key by key, as a person types; "\n" is Enter.
    function type(s) {
        for (let i = 0; i < s.length; i++) {
            if (s[i] === "\n") keyClick(Qt.Key_Return);
            else keyClick(s[i]);
            wait(5);
        }
        wait(40);
    }
    // Save and open again five times: every file written is the same, and is returned without trailing newlines.
    function saved() {
        const first = ed.markdown();
        let m = first;
        for (let i = 0; i < 5; i++) {
            ed.load(m);
            m = ed.markdown();
            compare(m, first, "save " + (i + 2) + " differs from the first");
        }
        return first.replace(/\n+$/, "");
    }

    function test_typed_corpus_data() {
        return [
            { tag: "heading shortcut", keys: "### 1", file: "### 1" },
            { tag: "heading then body", keys: "# Title\nbody", file: "# Title\n\nbody" },
            { tag: "heading after text", keys: "intro\n### 1\nafter", file: "intro\n\n### 1\n\nafter" },
            { tag: "bullets", keys: "- one\ntwo", file: "- one\n- two" },
            { tag: "numbers", keys: "1. a\nb", file: "1.  a\n2.  b" },
            { tag: "checklist", keys: "[] t\nu", file: "- [ ] t\n- [ ] u" },
            { tag: "quote", keys: "> quote", file: "> quote" },
            { tag: "fence", keys: "```\ncode # x <y> \\z *w*", file: "```\ncode # x <y> \\z *w*\n```" },
            { tag: "fence in a checklist", keys: "[] a\n```\nx", file: "- [ ] a\n\n```\nx\n```" },
            { tag: "literal marks mid-text", keys: "a # b * c - d [ ] e \\ f", file: "a # b * c - d [ ] e \\ f" },
            { tag: "hashtag and bang", keys: "#tag and !bang", file: "#tag and !bang" },
            { tag: "angle brackets", keys: "x <tag> & y", file: "x <tag> & y" }
        ];
    }
    function test_typed_corpus(row) {
        fresh("");
        type(row.keys);
        compare(saved(), row.file);
    }

    function test_styles_from_keys() {
        fresh("");
        type("a ");
        keyClick(Qt.Key_B, Qt.ControlModifier);
        type("bold");
        keyClick(Qt.Key_B, Qt.ControlModifier);
        type(" c");
        compare(saved(), "a **bold** c");
        fresh("");
        type("use x<y> now");
        ed.edit.select(4, 8);
        keyClick(Qt.Key_E, Qt.ControlModifier);
        compare(saved(), "use `x<y>` now");
        fresh("");
        type("see site");
        ed.edit.select(4, 8);
        ed.link("https://example.com/a_b");
        compare(saved(), "see [site](https://example.com/a_b)");
    }

    // A line that starts with a mark typed as text (pasted, or typed before the shortcut ran) becomes the block, not "### \### 1".
    function test_typed_mark_then_block() {
        fresh("");
        ed.edit.cursorSelection.text = "### 1";
        compare(ed.markdown().replace(/\n+$/, ""), "\\### 1");
        keyClick(Qt.Key_3, Qt.ControlModifier);
        compare(saved(), "### 1");
        fresh("");
        ed.edit.cursorSelection.text = "- x";
        keyClick(Qt.Key_8, Qt.ControlModifier | Qt.ShiftModifier);
        compare(saved(), "- x");
    }

    // Text moved into a code block and back keeps its characters, however many times.
    function test_code_block_toggle_keeps_text() {
        fresh("");
        type("a\\b <d> #e *f*");
        for (let i = 0; i < 3; i++) {
            ed.block("code");
            compare(saved(), "```\na\\b <d> #e *f*\n```");
            ed.block("code");
            compare(ed.edit.getText(0, ed.edit.length), "a\\b <d> #e *f*");
        }
    }

    // Notes written elsewhere keep their text: HTML stays, code spans stay as they are. Qt may drop escapes it does not
    // need on the first save (file differs from md); from then on the file stays the same.
    function test_files_from_elsewhere_data() {
        return [
            { tag: "html", md: "x <!-- note --> <b>y</b>\n\n<div>z</div>" },
            { tag: "code spans", md: "use `a\\b` and `<c>` and `*d*` and ``a`b``" },
            { tag: "escapes", md: "\\# not a heading, 1\\. not a list, \\*not em\\*, \\[not](link)", file: "\\# not a heading, 1. not a list, \\*not em*, \\[not](link)" },
            { tag: "backslashes", md: "C:\\dir\\file and \\\\" },
            { tag: "quotes", md: "> one\n\n> two **b**\n\nafter", file: "> one\n> \n> two **b**\n\nafter" },
            { tag: "rules", md: "a\n\n- - -\nb\n\n- - -\n> q\n\n- - -", file: "a\n\n- - -\nb\n\n- - -\n> q\n\n- - -" },
            { tag: "rule from elsewhere", md: "a\n\n---\n\nb\n\n***\n", file: "a\n\n- - -\nb\n\n- - -" },
            { tag: "mixed", md: "# T\n\n- [ ] a `<b>`\n- [x] c\n\n```\n\\<raw> \\\\\n```\n\n> q\n\n[l](https://x.y/a_b) **b** *i* ~~s~~",
              file: "# T\n\n- [ ] a `<b>`\n- [x] c\n\n```\n\\<raw> \\\\\n```\n> q\n\n[l](https://x.y/a_b) **b** *i* ~~s~~" }
        ];
    }
    function test_files_from_elsewhere(row) {
        fresh(row.md);
        compare(saved(), row.file || row.md);
    }

    // Quote and rule from the format bar land as Markdown and stay the same over five saves.
    function test_quote_and_rule_from_the_bar() {
        fresh("");
        type("said");
        ed.block("quote");
        compare(saved(), "> said");
        ed.block("quote");
        compare(saved(), "said");
        ed.rule();
        type("next");
        compare(saved(), "said\n\n- - -\nnext");
        fresh("end");
        ed.rule();
        compare(saved(), "end\n\n- - -");
        // Opened again, the caret at its end, as a person clicks below the rule.
        ed.edit.cursorPosition = ed.edit.length;
        type("x");
        ed.block("quote");
        compare(saved(), "end\n\n- - -\n> x");
    }

    // A new or empty note starts plain, whatever styles the end of the note before had.
    function test_next_note_starts_plain_data() {
        return [{ tag: "styles", md: "x ~~s~~ `c`" }, { tag: "heading", md: "# H" }, { tag: "quote", md: "> q" }, { tag: "code", md: "```\nc\n```" }];
    }
    function test_next_note_starts_plain(row) {
        fresh(row.md);
        fresh("");
        type("plain");
        compare(saved(), "plain");
    }
}
