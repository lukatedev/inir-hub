const assert = require("assert");
const M = require("./load")("MdOps.js");
const { A, B } = M;
let n = 0;
const t = (name, fn) => { fn(); n++; };

t("setBlock heading on caret line", () => {
    assert.equal(M.setBlock("one\n\ntw" + A + "o\n\nthree", "h2"), "one\n\n## tw" + A + "o\n\nthree");
});
t("setBlock list joins neighbours and toggles off", () => {
    const md = "- a\n- b" + A;
    assert.equal(M.setBlock("para\n\n" + A + "x", "ul"), "para\n\n- " + A + "x");
    assert.equal(M.setBlock(md, "ul"), "- a\n\nb" + A);
    assert.equal(M.setBlock("a" + A + "\nb" + B, "ol"), "1. a" + A + "\n1. b" + B);
});
t("setBlock task keeps checked and converts back", () => {
    assert.equal(M.setBlock("- [x] a" + A, "task"), "a" + A);
    assert.equal(M.setBlock("- [x] a" + A, "ul"), "- a" + A);
    assert.equal(M.setBlock("- a" + A, "task"), "- [ ] a" + A);
});
t("setBlock code wraps and unwraps", () => {
    assert.equal(M.setBlock("x" + A, "code"), "```\nx" + A + "\n```");
    assert.equal(M.setBlock("```\nx" + A + "\ny\n```", "code"), "x" + A + "\n\ny");
    assert.equal(M.setBlock("```\nx" + A + "\n```", "h1"), "# x" + A);
});
t("setBlock without a mark changes nothing", () => assert.equal(M.setBlock("a", "h1"), "a"));
t("enter after a heading starts a paragraph", () => {
    assert.equal(M.enterEdit("# Ti" + A + "tle"), "# Ti\n\n" + A + "tle");
    assert.equal(M.enterEdit("# Title" + A), "# Title\n\n" + A);
});
t("enter in lists continues and leaves on an empty item", () => {
    assert.equal(M.enterEdit("- a" + A), "- a\n- " + A);
    assert.equal(M.enterEdit("- [x] a" + A), "- [x] a\n- [ ] " + A);
    assert.equal(M.enterEdit("1. a" + A + "b"), "1. a\n1. " + A + "b");
    assert.equal(M.enterEdit("- a\n- " + A), "- a\n\n" + A);
    assert.equal(M.enterEdit("plain" + A), null);
});
t("enter on an empty code line leaves the block", () => {
    assert.equal(M.enterEdit("```\nx\n" + A + "\n```"), "```\nx\n```\n\n" + A);
    assert.equal(M.enterEdit("```\nx" + A + "\n```"), null);
});
t("wrapInline code and link", () => {
    assert.equal(M.wrapInline("a " + A + "b" + B + " c", "code"), "a `" + A + "b" + B + "` c");
    assert.equal(M.wrapInline("a `" + A + "b" + B + "` c", "code"), "a " + A + "b" + B + " c");
    assert.equal(M.wrapInline("a " + A + "**b**" + B, "code"), "a `" + A + "b" + B + "`");
    assert.equal(M.wrapInline("a " + A + "`b" + B + "` c", "code"), "a " + A + "b" + B + " c");
    assert.equal(M.wrapInline("a " + A + "b" + B, "link", "https://example.com"), "a [" + A + "b" + B + "](https://example.com)");
    assert.equal(M.wrapInline("[" + A + "b" + B + "](https://example.com)", "link", ""), A + "b" + B);
    assert.equal(M.wrapInline("[" + A + "b" + B + "](https://example.com)", "link", "https://example.com/z"), "[" + A + "b" + B + "](https://example.com/z)");
    assert.equal(M.wrapInline("a " + A + B, "link", "https://example.com"), "a [" + A + "https://example.com" + B + "](https://example.com)");
});
t("shortcutOf", () => {
    assert.deepEqual(M.shortcutOf("# ", true), { kind: "h1", length: 2 });
    assert.deepEqual(M.shortcutOf("x\u2029### ", false), { kind: "h3", length: 4 });
    assert.deepEqual(M.shortcutOf("x\u20291. ", false), { kind: "ol", length: 3 });
    assert.deepEqual(M.shortcutOf("\u2029[] ", false), { kind: "task", length: 3 });
    assert.deepEqual(M.shortcutOf("- ", true), { kind: "ul", length: 2 });
    assert.equal(M.shortcutOf("ab- ", false), null);
    assert.equal(M.shortcutOf("ab# ", true), null);
    assert.equal(M.shortcutOf("#### ", true), null);
});
t("setBlock uses a mark typed as text instead of keeping it", () => {
    assert.equal(M.setBlock("\\### 1" + A, "h3"), "### 1" + A);
    assert.equal(M.setBlock("\\- x" + A, "ul"), "- x" + A);
    assert.equal(M.setBlock("1\\. x" + A, "ol"), "1. x" + A);
    assert.equal(M.setBlock("\\### 1" + A, "p"), "\\### 1" + A);
});
t("code blocks take the text, and give it back as text", () => {
    assert.equal(M.setBlock("- [ ] \\### x" + A, "code"), "```\n### x" + A + "\n```");
    assert.equal(M.setBlock("a\\\\b **c** \\*d*" + A, "code"), "```\na\\b c *d*" + A + "\n```");
    assert.equal(M.setBlock("```\n# a\\b <c>" + A + "\n```", "p"), "\\# a\\\\b \\<c\\>" + A);
    assert.equal(M.setBlock("```\n- x" + A + "\n```", "h1"), "# \\- x" + A);
});
t("toEditor keeps < as text outside code", () => {
    assert.equal(M.toEditor("a <b> \\<c> \\\\<d> `<e>`"), "a \\<b> \\<c> \\\\\\<d> `<e>`");
    assert.equal(M.toEditor("```\n<x>\n```"), "```\n<x>\n```");
});
t("fromEditor drops the escapes Markdown does not need", () => {
    assert.equal(M.fromEditor("a \\\\ f \\<t> \\!x \\![i](u)"), "a \\ f <t> !x \\![i](u)");
    assert.equal(M.fromEditor("C:\\\\dir\\\\ \\\\* \\\\"), "C:\\dir\\ \\\\* \\\\");
    assert.equal(M.fromEditor("\\#tag\n\\# x\n\\#\n- \\#t\n## \\#t"), "#tag\n\\# x\n\\#\n- #t\n## #t");
    assert.equal(M.fromEditor("x `a\\\\b` `\\<c>` ``a\\`b``"), "x `a\\b` `<c>` ``a`b``");
    assert.equal(M.fromEditor("```\n\\<k> \\\\\n  ```"), "```\n\\<k> \\\\\n```");
});
t("plainOf and literalOf", () => {
    assert.equal(M.plainOf("\\*a* **b** ~~c~~ ***d***"), "*a* b c d");
    assert.equal(M.literalOf("  # a*b [c] <d>"), "\\# a\\*b \\[c\\] \\<d\\>");
});
t("quotes toggle like lists and keep Enter to the editor", () => {
    assert.equal(M.setBlock("q" + A, "quote"), "> q" + A);
    assert.equal(M.setBlock("> q" + A, "quote"), "q" + A);
    assert.equal(M.setBlock("> q" + A, "h1"), "# q" + A);
    assert.equal(M.enterEdit("> q" + A), null);
});
t("a rule goes after the caret's block, the caret on a new paragraph", () => {
    assert.equal(M.insertRule("x" + A), "x\n\n- - -\n\n" + A);
    assert.equal(M.insertRule("a\n\nb" + A + "c\n\nd"), "a\n\nbc\n\n- - -\n\n" + A + "\n\nd");
    assert.equal(M.insertRule(A), "- - -\n\n" + A);
    assert.equal(M.kindOf("- - -"), "hr");
    assert.equal(M.enterEdit("- - -\n\nx" + A), null);
});
t("a rule that ends the note survives Qt", () => {
    assert.equal(M.toEditor("a\n\n- - -\n"), "a\n\n- - -\n\n\u00A0");
    assert.equal(M.fromEditor("a\n\n- - -\n\u00A0\n\n"), "a\n\n- - -\n");
    assert.equal(M.toEditor("a\n---"), "a\n---");
    assert.equal(M.fromEditor("a\n\n\u00A0"), "a\n\n\u00A0");
    assert.equal(M.fromEditor("a\n\n- - -\n\u00A0x\n\n"), "a\n\n- - -\nx\n\n");
    assert.equal(M.fromEditor("a\n\n- - -\n> \u00A0x"), "a\n\n- - -\n> x");
});
console.log("md ops: " + n + " groups ok");
