import { beforeAll, describe, expect, it, vi } from "vitest";
import { COPY_MARK, htmlToNoteText } from "./html-to-note-text";

const ops = (html: string) => htmlToNoteText(html).ops;

const text = (insert: string, attributes?: Record<string, unknown>) =>
  attributes ? { insert, attributes } : { insert };

beforeAll(() => {
  vi.stubGlobal("DOMParser", WellFormedParser);
});

describe("lines", () => {
  it.each([
    ["paragraphs", "<p>one</p><p>two</p>", "one\ntwo\n"],
    ["part of a line", "<span>some words</span>", "some words"],
    ["text after a block", "<p>one</p>two", "one\ntwo"],
    ["line breaks", "a<br>b<br><br>c", "a\nb\n\nc"],
    ["a break that ends a block", "<p>one<br></p><p>two</p>", "one\ntwo\n"],
    ["an empty line", "<p>one</p><p><br></p><p>two</p>", "one\n\ntwo\n"],
    [
      "a line with a space",
      "<p>one</p><p>&nbsp;</p><p>two</p>",
      "one\n\ntwo\n",
    ],
    ["an empty block", "<p>one</p><p></p><p>two</p>", "one\ntwo\n"],
    ["empty lines around the text", "<p><br></p><p>one</p><br>", "one\n"],
    ["nested blocks", "<div><div>one</div><div>two</div></div>", "one\ntwo\n"],
    ["Chrome's last break", 'a<br class="Apple-interchange-newline">', "a"],
    [
      "a line break between Google Docs paragraphs",
      '<b id="docs-internal-guid-1" style="font-weight:normal"><p>one</p><br><p>two</p></b>',
      "one\n\ntwo\n",
    ],
    [
      "a picture on its own",
      '<p>one</p><p><img src="a"></p><p>two</p>',
      "one\ntwo\n",
    ],
    ["a first line indent", '<p style="text-indent:2em">one</p>', "one\n"],
  ])("reads %s", (_name, html, expected) => {
    expect(ops(html)).toEqual([text(expected)]);
  });
});

describe("spaces", () => {
  it.each([
    ["runs of spaces", "<p>a  \n b</p>", "a b\n"],
    ["the ends of a line", "<p>  a  </p>", "a\n"],
    ["between two elements", "<p><i> </i>a <span> b</span></p>", "a b\n"],
    ["around a picture", '<p>a <img src="b"> c</p>', "a c\n"],
    ["no-break spaces", "<p>a&nbsp;&nbsp;b</p>", "a  b\n"],
    ["a space copied with a word", " a ", " a "],
    ["the layout around a copy", "\n<p>a</p>\n", "a\n"],
    [
      "kept spaces",
      '<p style="white-space:pre-wrap">a  b\n c</p>',
      "a  b\n c\n",
    ],
    [
      "kept line breaks",
      '<p style="white-space:pre-line">a  b\n c</p>',
      "a b\nc\n",
    ],
  ])("reads %s", (_name, html, expected) => {
    expect(ops(html)).toEqual([text(expected)]);
  });
});

describe("formats", () => {
  it.each([
    ["<b>a</b>", { bold: true }],
    ['<span style="font-weight:600">a</span>', { bold: true }],
    ['<strong style="font-weight:400">a</strong>', undefined],
    ['<b><span style="font-weight:normal">a</span></b>', undefined],
    ["<em>a</em>", { italic: true }],
    ['<i style="font-style:normal">a</i>', undefined],
    ["<u>a</u>", { underline: true }],
    ['<span style="text-decoration:line-through">a</span>', { strike: true }],
    ["<kbd>a</kbd>", { code: true }],
    ['<mark class="hl" data-hl="green">a</mark>', { highlight: "green" }],
    ['<mark data-hl="lime">a</mark>', undefined],
    ['<span style="color:red;font-size:30px">a</span>', undefined],
  ])("reads %s", (html, formats) => {
    expect(ops(html)).toEqual([text("a", formats)]);
  });

  it.each([
    ["https://example.com/a", "https://example.com/a"],
    ["www.example.com", "https://www.example.com"],
    [
      "mailto:a@example.com?subject=two words",
      "mailto:a@example.com?subject=two%20words",
    ],
    ["javascript:alert(1)", undefined],
    ["intent:a", undefined],
    ["/page", undefined],
    ["#top", undefined],
  ])("links to %s", (address, link) => {
    expect(ops(`<a href="${address}"><u>a</u></a>`)).toEqual([
      text("a", link ? { link } : { underline: true }),
    ]);
  });
});

describe("kinds of lines", () => {
  it.each([
    ["<h2>a</h2>", { header: 2 }],
    ["<h5>a</h5>", { header: 3 }],
    ["<h1><b>a</b></h1>", { header: 1 }],
    ["<blockquote><p>a</p></blockquote>", { blockquote: true }],
    ["<pre><code>a</code></pre>", { "code-block": "plain" }],
    ["<ul><li>a</li></ul>", { list: "bullet" }],
    ["<ol><li><p>a</p></li></ol>", { list: "ordered" }],
    ['<ul data-checked="true"><li>a</li></ul>', { list: "checked" }],
    ['<ul><li data-list="unchecked">a</li></ul>', { list: "unchecked" }],
    [
      '<ul><li><input type="checkbox" checked> a</li></ul>',
      { list: "checked" },
    ],
    [
      '<ul><li role="checkbox" aria-checked="false">a</li></ul>',
      { list: "unchecked" },
    ],
    ['<ol><li class="ql-indent-2">a</li></ol>', { list: "ordered", indent: 2 }],
    [
      '<p style="mso-list:l0 level2 lfo1"><span style="mso-list:Ignore">1.</span>a</p>',
      { list: "ordered", indent: 1 },
    ],
  ])("reads %s", (html, line) => {
    expect(ops(html)).toEqual([text("a"), text("\n", line)]);
  });

  it("reads a Word paragraph taken out of its list as plain text", () => {
    const html = '<p class="MsoListBullet" style="mso-list:none">a</p>';
    expect(ops(html)).toEqual([text("a\n")]);
  });

  it("puts a list inside an item one level deeper, up to the deepest", () => {
    const html = "<ul><li>a".repeat(5) + "</li></ul>".repeat(5);
    expect(
      ops(html).flatMap(({ attributes }) => attributes?.indent ?? []),
    ).toEqual([1, 2, 3, 3]);
  });

  it("keeps the spaces and lines of code", () => {
    expect(ops("<pre>a  <b>b</b>\n\n\tc\n</pre>")).toEqual([
      text("a  b"),
      text("\n\n", { "code-block": "plain" }),
      text("\tc"),
      text("\n", { "code-block": "plain" }),
    ]);
  });
});

describe("tables", () => {
  const row = (...cells: string[]) => `<tr>\n${cells.join("\n")}\n</tr>`;
  const table = (...rows: string[]) => `<table>${rows.join("\n")}</table>`;

  it.each([
    ["one line a row", ["<th>a</th>", "<td><p>b</p></td>"], "a\tb\n"],
    [
      "empty cells",
      ["<td></td>", "<td>a</td>", "<td></td>", "<td>b</td>", "<td></td>"],
      "a\t\tb\n",
    ],
    [
      "several lines",
      ["<td>a</td>", "<td><p>b</p><p>c</p></td>", "<td>d</td>"],
      "a\nb\nc\nd\n",
    ],
  ])("reads %s", (_name, cells, expected) => {
    expect(ops(table(row(...cells), row("<td></td>")))).toEqual([
      text(expected),
    ]);
  });

  it("keeps the kind of a list in a cell", () => {
    const cells = ["<td>a</td>", "<td><ul><li>b</li></ul></td>"];
    expect(ops(table(row(...cells)))).toEqual([
      text("a\nb"),
      text("\n", { list: "bullet" }),
    ]);
  });
});

describe("what is left out", () => {
  it.each([
    '<img src="a" onerror="alert(1)">',
    "<script>alert(1)</script><style>p{}</style>",
    '<p style="display:none">a</p><p hidden>b</p>',
    '<span style="visibility:hidden">a</span>',
    "<p></p><br>",
  ])("has no text for %s", (html) => {
    expect(ops(html)).toEqual([]);
  });
});

describe("a copy made in Anchor", () => {
  it("keeps empty lines, tabs, spaces at the end and bold headings", () => {
    const html =
      "<p></p><h1></h1><p>a\tb&nbsp;&nbsp;</p><h2>c<strong>d</strong></h2><p></p>";
    expect(ops(COPY_MARK + html)).toEqual([
      text("\n"),
      text("\n", { header: 1 }),
      text("a\tb  \nc"),
      text("d", { bold: true }),
      text("\n", { header: 2 }),
      text("\n"),
    ]);
  });

  it("keeps an address as the note had it", () => {
    expect(ops(`${COPY_MARK}<a href="example.com">a</a>`)).toEqual([
      text("a", { link: "example.com" }),
    ]);
    expect(ops(`${COPY_MARK}<a href="javascript:a">a</a>`)).toEqual([
      text("a"),
    ]);
  });

  it("tells an empty item from the items around a deeper one", () => {
    const inner = "<ul><li>a</li></ul>";
    expect(ops(`${COPY_MARK}<ul><li><br>${inner}</li></ul>`)).toEqual([
      text("\n", { list: "bullet" }),
      text("a"),
      text("\n", { list: "bullet", indent: 1 }),
    ]);
    expect(ops(`${COPY_MARK}<ul><li>${inner}</li></ul>`)).toEqual([
      text("a"),
      text("\n", { list: "bullet", indent: 1 }),
    ]);
  });
});

class WellFormedParser {
  parseFromString(html: string) {
    const body = new FakeElement("body", {}, null);
    let open = body;
    for (const [tag, close, name, attributes] of html.matchAll(
      /<(\/?)(\w+)((?:\s+[\w-]+(?:="[^"]*")?)*)\s*>|[^<]+/g,
    )) {
      if (!name)
        open.childNodes.push({ nodeType: 3, data: withoutEntities(tag) });
      else if (close) open = open.parent ?? body;
      else {
        const element = new FakeElement(name, attributesOf(attributes), open);
        open.childNodes.push(element);
        if (!/^(br|hr|img|input)$/.test(name)) open = element;
      }
    }
    return { body };
  }
}

const withoutEntities = (data: string) => data.replaceAll("&nbsp;", "\u00a0");

const attributesOf = (source: string) =>
  Object.fromEntries(
    [...source.matchAll(/([\w-]+)(?:="([^"]*)")?/g)].map(
      ([, name, value = ""]) => [name, value],
    ),
  );

class FakeElement {
  readonly nodeType = 1;
  readonly childNodes: (FakeElement | { nodeType: 3; data: string })[] = [];

  constructor(
    readonly localName: string,
    private readonly attributes: Record<string, string>,
    readonly parent: FakeElement | null,
  ) {}

  get children(): FakeElement[] {
    return this.childNodes.filter((node) => node instanceof FakeElement);
  }
  get firstChild() {
    return this.childNodes[0] ?? null;
  }
  get previousElementSibling() {
    const siblings = this.parent?.children ?? [];
    return siblings[siblings.indexOf(this) - 1] ?? null;
  }
  get className() {
    return this.attributes.class ?? "";
  }
  get classList() {
    return {
      contains: (name: string) => this.className.split(" ").includes(name),
    };
  }
  getAttribute(name: string) {
    return this.attributes[name] ?? null;
  }
  hasAttribute(name: string) {
    return name in this.attributes;
  }
}
