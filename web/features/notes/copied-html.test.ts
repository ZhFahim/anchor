import { describe, expect, it, vi } from "vitest";
import {
  type ClipboardCopyEvent,
  copyCleanSelection,
  serializeRangeToCleanHtml,
} from "./copied-html";

type ComputedStyleStub = Partial<{
  display: string;
  position: string;
  float: string;
  visibility: string;
  userSelect: string;
  webkitUserSelect: string;
  whiteSpace: string;
}>;

class MiniNode {
  nodeType: number;
  parentNode: MiniElement | null = null;
  childNodes: MiniNode[] = [];

  constructor(nodeType: number) {
    this.nodeType = nodeType;
  }

  get parentElement(): MiniElement | null {
    return this.parentNode;
  }

  get firstChild(): MiniNode | null {
    return this.childNodes[0] ?? null;
  }

  hasChildNodes(): boolean {
    return this.childNodes.length > 0;
  }

  contains(other: MiniNode | null): boolean {
    for (let cur = other; cur; cur = cur.parentNode) {
      if (cur === this) return true;
    }
    return false;
  }
}

class MiniText extends MiniNode {
  data: string;

  constructor(data: string) {
    super(3);
    this.data = data;
  }
}

class MiniElement extends MiniNode {
  localName: string;
  ownerDocument: MiniDocument;
  attributes = new Map<string, string>();
  computed: ComputedStyleStub = {};

  constructor(
    doc: MiniDocument,
    tag: string,
    attrs: Record<string, string> = {},
    computed: ComputedStyleStub = {},
  ) {
    super(1);
    this.ownerDocument = doc;
    this.localName = tag.toLowerCase();
    for (const [k, v] of Object.entries(attrs)) this.attributes.set(k, v);
    this.computed = computed;
  }

  append(...nodes: (MiniNode | string)[]) {
    for (const item of nodes) {
      const node = typeof item === "string" ? new MiniText(item) : item;
      if (node.parentNode) {
        const idx = node.parentNode.childNodes.indexOf(node);
        if (idx >= 0) node.parentNode.childNodes.splice(idx, 1);
      }
      node.parentNode = this;
      this.childNodes.push(node);
    }
    return this;
  }

  getAttribute(name: string): string | null {
    return this.attributes.get(name) ?? null;
  }

  setAttribute(name: string, value: string) {
    this.attributes.set(name, value);
  }

  removeAttribute(name: string) {
    this.attributes.delete(name);
  }

  hasAttribute(name: string): boolean {
    return this.attributes.has(name);
  }

  matches(selector: string): boolean {
    const classes = (this.getAttribute("class") ?? "").split(/\s+/);
    return selector.split(",").some((raw) => {
      const part = raw.trim();
      if (part.startsWith(".")) return classes.includes(part.slice(1));
      return part.toLowerCase() === this.localName;
    });
  }

  closest(selector: string): MiniElement | null {
    for (let cur: MiniElement | null = this; cur; cur = cur.parentElement) {
      if (cur.matches(selector)) return cur;
    }
    return null;
  }

  cloneNode(): MiniElement {
    return new MiniElement(
      this.ownerDocument,
      this.localName,
      Object.fromEntries(this.attributes),
      this.computed,
    );
  }

  get innerHTML(): string {
    return this.childNodes.map(serializeNode).join("");
  }
}

const VOID_HTML = new Set(["br", "hr"]);

function serializeNode(node: MiniNode): string {
  if (node instanceof MiniText) return node.data;
  const el = node as MiniElement;
  const attrs = [...el.attributes.entries()]
    .map(([k, v]) => ` ${k}="${v}"`)
    .join("");
  if (VOID_HTML.has(el.localName)) return `<${el.localName}${attrs}>`;
  return `<${el.localName}${attrs}>${el.innerHTML}</${el.localName}>`;
}

const INLINE_HTML = new Set([
  "span",
  "a",
  "strong",
  "b",
  "em",
  "i",
  "u",
  "s",
  "strike",
  "del",
  "ins",
  "code",
  "mark",
  "br",
]);

class MiniDocument {
  body: MiniElement;
  documentElement: MiniElement;
  defaultView: {
    getSelection: () => unknown;
    getComputedStyle: (el: Element) => CSSStyleDeclaration;
  };
  private selection: unknown = null;

  constructor() {
    this.documentElement = new MiniElement(this, "html");
    this.body = new MiniElement(this, "body");
    this.documentElement.append(this.body);
    this.defaultView = {
      getSelection: () => this.selection,
      getComputedStyle: (el) => {
        const mini = el as unknown as MiniElement;
        const c = mini.computed ?? {};
        const defaultDisplay = INLINE_HTML.has(mini.localName)
          ? "inline"
          : "block";
        return {
          display: c.display ?? defaultDisplay,
          position: c.position ?? "static",
          float: c.float ?? "none",
          visibility: c.visibility ?? "visible",
          userSelect: c.userSelect ?? "auto",
          whiteSpace: c.whiteSpace ?? "normal",
          getPropertyValue: (prop: string) =>
            prop === "-webkit-user-select" ? (c.webkitUserSelect ?? "") : "",
        } as unknown as CSSStyleDeclaration;
      },
    };
  }

  setSelection(sel: unknown) {
    this.selection = sel;
  }

  createElement(tag: string) {
    return new MiniElement(this, tag);
  }

  createTextNode(data: string) {
    return new MiniText(data);
  }

  el(
    tag: string,
    attrs: Record<string, string> = {},
    children: (MiniNode | string)[] = [],
    computed: ComputedStyleStub = {},
  ) {
    return new MiniElement(this, tag, attrs, computed).append(...children);
  }
}

function makeRange(
  startContainer: MiniNode,
  startOffset: number,
  endContainer: MiniNode,
  endOffset: number,
  commonAncestorContainer: MiniNode,
  intersects: (node: MiniNode) => boolean = () => true,
): Range {
  return {
    collapsed: startContainer === endContainer && startOffset === endOffset,
    startContainer,
    startOffset,
    endContainer,
    endOffset,
    commonAncestorContainer,
    intersectsNode: (node: Node) => intersects(node as unknown as MiniNode),
  } as unknown as Range;
}

function makeCopyEvent(target: EventTarget | null = null) {
  const data = new Map<string, string>();
  const preventDefault = vi.fn(() => {
    event.defaultPrevented = true;
  });
  const event: ClipboardCopyEvent = {
    defaultPrevented: false,
    target,
    clipboardData: {
      setData: (type: string, value: string) => {
        data.set(type, value);
      },
    },
    preventDefault,
  };
  return { event, data, preventDefault };
}

describe("serializeRangeToCleanHtml", () => {
  it("strips theme styles and non-content chrome while keeping semantic tags", () => {
    const doc = new MiniDocument();
    const article = doc.el("article", { class: "note ed ro" });
    const title = doc.el(
      "h1",
      { class: "n-title", style: "color: rgb(234, 234, 234)" },
      ["Dark Title"],
    );
    const list = doc.el("ol", {}, [
      doc.el("li", { "data-list": "checked", class: "ql-indent-1 done" }, [
        doc.el("span", { class: "ql-ui", contenteditable: "false" }, ["•"]),
        doc.el(
          "mark",
          {
            class: "hl extra",
            "data-hl": "yellow",
            style: "background-color: rgb(17, 18, 20)",
          },
          ["Done"],
        ),
      ]),
    ]);
    article.append(title, list);
    doc.body.append(article);

    const range = makeRange(
      article,
      0,
      article,
      article.childNodes.length,
      article,
    );
    const html = serializeRangeToCleanHtml(
      range,
      article as unknown as Element,
    );
    expect(html).toBe(
      '<h1>Dark Title</h1><ol><li data-list="checked" class="ql-indent-1"><mark class="hl" data-hl="yellow">Done</mark></li></ol>',
    );
  });

  it("preserves heading ancestor wrapper when selecting text inside a heading", () => {
    const doc = new MiniDocument();
    const headingText = new MiniText("Section Heading");
    const h2 = doc.el("h2", { class: "x-h1", style: "color: #eaeaea" }, [
      headingText,
    ]);
    const article = doc.el("article", {}, [h2]);
    doc.body.append(article);

    const range = makeRange(headingText, 0, headingText, 15, headingText);
    expect(
      serializeRangeToCleanHtml(range, article as unknown as Element),
    ).toBe("<h2>Section Heading</h2>");
  });

  it("excludes user-select: none (inherited) and hidden subtrees like avatar initials", () => {
    const doc = new MiniDocument();
    const avatarFallback = doc.el("span", {}, ["Z"], { userSelect: "auto" });
    const avatar = doc.el(
      "span",
      { "data-slot": "avatar", class: "select-none" },
      [avatarFallback],
      { userSelect: "none" },
    );
    const hiddenDraft = doc.el("div", { hidden: "" }, ["Secret draft"]);
    const displayNone = doc.el("div", {}, ["Hidden CSS"], { display: "none" });
    const meta = doc.el("div", { class: "meta" }, [
      doc.el("span", {}, ["Edited today"]),
      doc.el("span", {}, [avatar, "Shared by Zed"]),
    ]);
    const article = doc.el("article", {}, [meta, hiddenDraft, displayNone]);
    doc.body.append(article);

    const range = makeRange(
      article,
      0,
      article,
      article.childNodes.length,
      article,
    );
    const html = serializeRangeToCleanHtml(
      range,
      article as unknown as Element,
    );
    expect(html).toBe(
      "<div><span>Edited today</span><span>Shared by Zed</span></div>",
    );
    expect(html).not.toContain("ZShared");
    expect(html).not.toContain("Secret draft");
    expect(html).not.toContain("Hidden CSS");
  });

  it("preserves white-space: pre-wrap on non-pre containers, keeps display: block on code-line spans (including blank lines), and resolves relative anchor hrefs", () => {
    const doc = new MiniDocument();
    const editor = doc.el(
      "div",
      { class: "ql-editor" },
      [
        doc.el("p", {}, ["a  b"], { whiteSpace: "pre-wrap" }),
        doc.el("div", { class: "ql-code-block" }, ["    indented()"], {
          whiteSpace: "pre-wrap",
        }),
      ],
      { whiteSpace: "pre-wrap" },
    );
    const pre = doc.el(
      "pre",
      { class: "code" },
      [
        doc.el("span", { class: "code-line" }, ["def f():"], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, [doc.el("br")], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, ["    return 1"], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
      ],
      { whiteSpace: "pre-wrap" },
    );
    const link = doc.el("a", { href: "/notes/2" }, ["Next note"]);
    (link as unknown as { href: string }).href = "https://anchor.test/notes/2";
    const article = doc.el("article", {}, [editor, pre, link]);
    doc.body.append(article);

    const range = makeRange(
      article,
      0,
      article,
      article.childNodes.length,
      article,
    );
    const html = serializeRangeToCleanHtml(
      range,
      article as unknown as Element,
    );
    expect(html).toBe(
      '<div style="white-space: pre-wrap"><p>a  b</p><div>    indented()</div></div>' +
        '<pre><span style="display: block">def f():</span><span style="display: block"><br></span><span style="display: block">    return 1</span></pre>' +
        '<a href="https://anchor.test/notes/2">Next note</a>',
    );
  });

  it("does not emit display: block on blockified sr-only or flex-child inline spans", () => {
    const doc = new MiniDocument();
    const srOnly = doc.el("span", { class: "sr-only" }, ["Changed: "], {
      display: "block",
      position: "absolute",
    });
    const para = doc.el("p", {}, [
      srOnly,
      doc.el("del", {}, ["final"]),
      doc.el("ins", {}, ["end"]),
      " para",
    ]);
    const meta = doc.el(
      "div",
      { class: "meta" },
      [
        doc.el("span", {}, ["Edited Dec 29, 2026"], { display: "block" }),
        doc.el("span", {}, ["19 words"], { display: "block" }),
        doc.el("span", {}, ["Shared by Zed"], { display: "block" }),
      ],
      { display: "flex" },
    );
    const article = doc.el("article", {}, [meta, para]);
    doc.body.append(article);

    const range = makeRange(
      article,
      0,
      article,
      article.childNodes.length,
      article,
    );
    expect(
      serializeRangeToCleanHtml(range, article as unknown as Element),
    ).toBe(
      "<div><span>Edited Dec 29, 2026</span><span>19 words</span><span>Shared by Zed</span></div>" +
        "<p><span>Changed: </span><del>final</del><ins>end</ins> para</p>",
    );
  });
});

describe("copyCleanSelection", () => {
  it("serializes all ranges for multi-range selections in distinct blocks", () => {
    const doc = new MiniDocument();
    const t1 = new MiniText("First history line");
    const t2 = new MiniText("Middle line");
    const t3 = new MiniText("Second history line");
    const p1 = doc.el("p", {}, [t1]);
    const p2 = doc.el("p", {}, [t2]);
    const p3 = doc.el("p", {}, [t3]);
    const article = doc.el("article", {}, [p1, p2, p3]);
    doc.body.append(article);

    const r1 = makeRange(t1, 0, t1, t1.data.length, t1, (n) => n === t1);
    const r2 = makeRange(t3, 0, t3, t3.data.length, t3, (n) => n === t3);
    doc.setSelection({
      isCollapsed: false,
      rangeCount: 2,
      getRangeAt: (i: number) => (i === 0 ? r1 : r2),
      toString: () => "First history line\nSecond history line",
    });

    const { event, data, preventDefault } = makeCopyEvent(
      p1 as unknown as EventTarget,
    );
    expect(copyCleanSelection(event, article as unknown as Element)).toBe(true);
    expect(preventDefault).toHaveBeenCalledOnce();
    expect(data.get("text/plain")).toBe(
      "First history line\nSecond history line",
    );
    expect(data.get("text/html")).toBe(
      "<p>First history line</p><p>Second history line</p>",
    );
  });

  it("cleans selections that extend past the article boundary (e.g. Ctrl+A)", () => {
    const doc = new MiniDocument();
    const before = doc.el("div", { style: "color: rgb(234, 234, 234)" }, [
      "Header",
    ]);
    const article = doc.el("article", {}, [
      doc.el("h1", { style: "color: rgb(234, 234, 234)" }, ["Note Title"]),
    ]);
    doc.body.append(before, article);

    const range = makeRange(
      doc.body,
      0,
      doc.body,
      2,
      doc.body,
      (n) => doc.body.contains(n) && n !== doc.body,
    );
    doc.setSelection({
      isCollapsed: false,
      rangeCount: 1,
      getRangeAt: () => range,
      toString: () => "Header\nNote Title",
    });

    const { event, data } = makeCopyEvent(doc.body as unknown as EventTarget);
    expect(copyCleanSelection(event, article as unknown as Element)).toBe(true);
    expect(data.get("text/html")).toBe(
      "<div>Header</div><article><h1>Note Title</h1></article>",
    );
    expect(data.get("text/html")).not.toContain("rgb(");
  });

  it("builds accurate text/plain from cleaned DOM for blank code lines, repeated prose, and labelled diff blocks", () => {
    const doc = new MiniDocument();
    const prose = doc.el("p", {}, ["Run npm test first"]);
    const singleTrailingBlank = doc.el(
      "pre",
      { class: "code" },
      [
        doc.el("span", { class: "code-line" }, ["npm test"], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, [doc.el("br")], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
      ],
      { whiteSpace: "pre-wrap" },
    );
    const diffCode = doc.el(
      "pre",
      { class: "code" },
      [
        doc.el("span", { class: "sr-only" }, ["Changed: "], {
          display: "block",
          position: "absolute",
        }),
        doc.el("span", { class: "code-line" }, ["def f():"], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, [doc.el("br")], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, ["    x = 1"], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, [doc.el("br")], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, [doc.el("br")], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
        doc.el("span", { class: "code-line" }, ["    return 1"], {
          display: "block",
          whiteSpace: "pre-wrap",
        }),
      ],
      { whiteSpace: "pre-wrap" },
    );
    const after = doc.el("p", {}, ["After"]);
    const article = doc.el("article", {}, [
      prose,
      singleTrailingBlank,
      diffCode,
      after,
    ]);
    doc.body.append(article);

    const range = makeRange(
      article,
      0,
      article,
      article.childNodes.length,
      article,
    );
    doc.setSelection({
      isCollapsed: false,
      rangeCount: 1,
      getRangeAt: () => range,
      // Even if the browser's selection.toString() drops blank lines, text/plain comes from the cleaned DOM.
      toString: () =>
        "Run npm test first\nnpm test\nChanged: def f():\n    x = 1\n\n    return 1\nAfter",
    });

    const { event, data } = makeCopyEvent(article as unknown as EventTarget);
    expect(copyCleanSelection(event, article as unknown as Element)).toBe(true);
    expect(data.get("text/plain")).toBe(
      [
        "Run npm test first",
        "npm test",
        "",
        "Changed: ",
        "def f():",
        "",
        "    x = 1",
        "",
        "",
        "    return 1",
        "After",
      ].join("\n"),
    );
  });

  it("ignores selections wholly outside the article, inputs, and defaultPrevented events", () => {
    const doc = new MiniDocument();
    const dialogText = new MiniText("Dialog copy");
    const dialog = doc.el("div", { role: "dialog" }, [dialogText]);
    const article = doc.el("article", {}, [doc.el("p", {}, ["Note"])]);
    const textarea = doc.el("textarea", {}, ["Title"]);
    doc.body.append(article, dialog, textarea);

    const outsideRange = makeRange(
      dialogText,
      0,
      dialogText,
      dialogText.data.length,
      dialogText,
      (n) => dialog.contains(n),
    );
    doc.setSelection({
      isCollapsed: false,
      rangeCount: 1,
      getRangeAt: () => outsideRange,
      toString: () => "Dialog copy",
    });
    const outside = makeCopyEvent(dialog as unknown as EventTarget);
    expect(
      copyCleanSelection(outside.event, article as unknown as Element),
    ).toBe(false);
    expect(outside.preventDefault).not.toHaveBeenCalled();

    const insideText = article.childNodes[0].childNodes[0] as MiniText;
    const insideRange = makeRange(insideText, 0, insideText, 4, insideText);
    doc.setSelection({
      isCollapsed: false,
      rangeCount: 1,
      getRangeAt: () => insideRange,
      toString: () => "Note",
    });

    const inputCopy = makeCopyEvent(textarea as unknown as EventTarget);
    expect(
      copyCleanSelection(inputCopy.event, article as unknown as Element),
    ).toBe(false);

    const handledByQuill = makeCopyEvent(article as unknown as EventTarget);
    handledByQuill.event.defaultPrevented = true;
    expect(
      copyCleanSelection(handledByQuill.event, article as unknown as Element),
    ).toBe(false);
  });
});
