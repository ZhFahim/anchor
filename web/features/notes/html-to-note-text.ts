import Delta from "quill-delta";
import { HIGHLIGHTS } from "@/lib/design/tokens";
import { isFullUrl, isLikelyUrl, normalizeUrl } from "./link-utils";
import { MAX_LIST_INDENT } from "./quill-lines";

const MAX_HEADING = 3;

/** Must match isAnchorCopy on the phone. */
export const COPY_MARK = '<span data-anchor-copy=""></span>';

export const isAnchorCopy = (html: string) => html.includes("data-anchor-copy");

/**
 * A whole line ends in a line break that holds the line's kind; text copied
 * from inside a line has no break at its end.
 *
 * Must match html_to_note_text.dart on the phone.
 */
export function htmlToNoteText(html: string): Delta {
  const { body } = new DOMParser().parseFromString(html, "text/html");
  const reader = new HtmlReader(isAnchorCopy(html));
  reader.readChildren(body, { style: {}, kind: null, listDepth: 0 });
  return reader.text.toDelta();
}

const ELEMENT_NODE = 1;
const TEXT_NODE = 3;

const UNSEEN = /[\u200b\ufeff]/g;
const NUMBER_MARKER = /^(\d+|[a-zA-Z]|[ivxlcdmIVXLCDM]+)[.)]$/;

const wordSet = (words: string) => new Set(words.trim().split(/\s+/));

const ITALIC = wordSet("i em cite dfn var");
const STRUCK = wordSet("s strike del");
const CODE = wordSet("code kbd samp tt");
const LISTS = wordSet("ul ol menu dir");
const LIST_KINDS = wordSet("bullet ordered checked unchecked");

const ANCHOR_LINES = wordSet("p h1 h2 h3 li blockquote");

const LEFT_OUT = wordSet(`
  script style noscript template head title meta link base iframe frame
  frameset object embed applet param video audio source track canvas svg
  math img picture map area select option optgroup datalist textarea rt rp
  colgroup col
`);

const BLOCKS = wordSet(`
  address article aside blockquote caption center dd details dialog dir div
  dl dt fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6 header
  hgroup legend li main menu nav ol p pre section summary table tbody td
  tfoot th thead tr ul
`);
const BLOCK_DISPLAYS = wordSet(`
  block flex grid list-item table table-row flow-root
`);

/** Text right inside these is only the spaces between their tags. */
const TABLE_PARTS = wordSet("table thead tbody tfoot tr");

type Formats = Record<string, unknown>;

type LineKind = {
  formats: Formats;
  hasText: boolean;
};

type TextStyle = {
  isBold?: boolean;
  isItalic?: boolean;
  isUnderlined?: boolean;
  isStruck?: boolean;
  isCode?: boolean;
  link?: string;
  highlight?: string;
  keepsSpaces?: boolean;
  keepsBreaks?: boolean;
};

type Place = {
  style: TextStyle;
  /** Null for plain lines. */
  kind: LineKind | null;
  list?: string;
  listDepth: number;
  isListMarker?: boolean;
  row?: Row;
  needsLine?: boolean;
};

type Row = {
  kind: LineKind | null;
  runs: Run[];
  tabs: number;
};

type Run = { text: string; formats?: Formats };
type Line = { runs: Run[]; kind: LineKind | null; formats: Formats };
type Space = {
  formats?: Formats;
  isLeading: boolean;
  hasBreak: boolean;
};

class HtmlReader {
  readonly text: NoteText;

  constructor(private readonly isExact: boolean) {
    this.text = new NoteText(isExact);
  }

  readChildren(element: Element, place: Place) {
    const nodes = TABLE_PARTS.has(element.localName)
      ? element.children
      : element.childNodes;
    for (const node of nodes) {
      if (node.nodeType === TEXT_NODE)
        this.readText((node as Text).data, place);
      else if (node.nodeType === ELEMENT_NODE)
        this.readElement(node as Element, place);
    }
  }

  private readElement(element: Element, parent: Place) {
    const tag = element.localName;
    if (LEFT_OUT.has(tag) || element.hasAttribute("hidden")) return;
    const css = declarationsOf(element);
    const display = css.get("display") ?? "";
    if (display === "none" || css.get("visibility") === "hidden") return;
    const text = this.text;
    if (tag === "br") {
      // Chrome ends a copy that reaches a line's end with this one.
      if (!element.classList.contains("Apple-interchange-newline")) {
        text.endLine(parent.kind);
        parent.needsLine = false;
      }
      return;
    }
    if (tag === "hr") {
      text.endLineIfOpen(parent.kind);
      return;
    }
    if (tag === "input") {
      readCheckbox(element, parent.kind);
      return;
    }

    const wordList = css.get("mso-list");
    const kind = kindOf(element, parent, wordList) ?? parent.kind;
    const isList = LISTS.has(tag);
    const isCell = tag === "td" || tag === "th";
    const place: Place = {
      style: cssStyle(css, this.tagStyle(element, parent.style)),
      kind,
      list: isList ? listOf(element) : parent.list,
      listDepth: parent.listDepth + (isList ? 1 : 0),
      isListMarker: parent.isListMarker || wordList === "ignore",
      row: tag === "tr" ? { kind, runs: [], tabs: 0 } : undefined,
      needsLine:
        this.isExact && ANCHOR_LINES.has(tag) && !isListWrapper(element),
    };
    const isBlock = BLOCKS.has(tag) || BLOCK_DISPLAYS.has(display);
    if (isBlock) this.endLineOf(parent);
    const firstLine = text.lineCount;
    this.readChildren(element, place);
    if (isBlock) this.endLineOf(place);
    if (isCell && parent.row) text.endCell(parent.row, firstLine);
    if (place.row) text.endRow(place.row);
  }

  private endLineOf(place: Place) {
    if (place.needsLine) this.text.endLine(place.kind);
    else this.text.endLineIfOpen(place.kind);
    place.needsLine = false;
  }

  private readText(data: string, { kind, style, isListMarker }: Place) {
    const text = this.text;
    if (isListMarker) {
      // Word writes "1." or "a)" before a numbered paragraph and a symbol
      // before a bulleted one.
      if (kind?.formats.list && NUMBER_MARKER.test(data.trim()))
        kind.formats.list = "ordered";
      return;
    }
    if (kind && data.trim()) kind.hasText = true;
    if (kind?.formats["code-block"]) {
      this.readLines(data, kind, (line) => text.addKept(line));
      return;
    }
    const isBold = style.isBold && (this.isExact || !kind?.formats.header);
    const formats = textFormats({ ...style, isBold });
    if (!style.keepsBreaks) text.addCollapsed(data, formats);
    else if (style.keepsSpaces)
      this.readLines(data, kind, (line) =>
        text.addKept(line.replace(/\t/g, "  "), formats),
      );
    else this.readLines(data, kind, (line) => text.addCollapsed(line, formats));
  }

  private readLines(
    data: string,
    kind: LineKind | null,
    add: (line: string) => void,
  ) {
    data.split(/\r\n?|\n/).forEach((line, index) => {
      if (index) this.text.endLine(kind);
      if (line) add(line);
    });
  }

  private tagStyle(element: Element, parent: TextStyle): TextStyle {
    const style = { ...parent };
    const tag = element.localName;
    if (tag === "b" || tag === "strong") style.isBold = true;
    else if (ITALIC.has(tag)) style.isItalic = true;
    else if (tag === "u" || tag === "ins") style.isUnderlined = true;
    else if (STRUCK.has(tag)) style.isStruck = true;
    else if (CODE.has(tag)) style.isCode = true;
    else if (tag === "a") style.link = this.linkOf(element) ?? style.link;
    else if (tag === "pre") {
      style.keepsSpaces = true;
      style.keepsBreaks = true;
    }
    const highlight = element.getAttribute("data-hl") ?? "";
    if ((HIGHLIGHTS as readonly string[]).includes(highlight))
      style.highlight = highlight;
    return style;
  }

  private linkOf(link: Element): string | undefined {
    const address = (link.getAttribute("href") ?? "")
      .trim()
      .replace(/\s/g, "%20");
    // A note can hold an address without its scheme, like "example.com".
    if (this.isExact) return isLikelyUrl(address) ? address : undefined;
    return isFullUrl(address) ? normalizeUrl(address) : undefined;
  }
}

function kindOf(
  element: Element,
  { list, listDepth }: Place,
  wordList?: string,
): LineKind | null {
  const tag = element.localName;
  if (/^h[1-6]$/.test(tag))
    return lineKind({ header: Math.min(Number(tag[1]), MAX_HEADING) });
  if (tag === "blockquote") return lineKind({ blockquote: true });
  if (tag === "pre") return lineKind({ "code-block": "plain" });
  if (tag === "li")
    return listKind(
      itemListOf(element) ?? list ?? "bullet",
      itemLevelOf(element, listDepth),
    );
  if ((tag === "p" || tag === "div") && wordList && wordList !== "ignore")
    return listKind(
      "bullet",
      Number(/level(\d+)/.exec(wordList)?.[1] ?? 1) - 1,
    );
  return null;
}

function readCheckbox(input: Element, kind: LineKind | null) {
  if (input.getAttribute("type")?.toLowerCase() !== "checkbox") return;
  if (!kind?.formats.list || kind.hasText) return;
  kind.formats.list = input.hasAttribute("checked") ? "checked" : "unchecked";
}

const lineKind = (formats: Formats): LineKind => ({ formats, hasText: false });

function listKind(list: string, level: number): LineKind {
  const indent = Math.min(Math.max(level, 0), MAX_LIST_INDENT);
  return lineKind(indent ? { list, indent } : { list });
}

/** Quill 1 marks a checklist on the list. */
function listOf(list: Element): string {
  const checked = list.getAttribute("data-checked");
  if (checked === "true") return "checked";
  if (checked === "false") return "unchecked";
  return list.localName === "ol" ? "ordered" : "bullet";
}

function itemListOf(item: Element): string | null {
  const named = item.getAttribute("data-list");
  if (named && LIST_KINDS.has(named)) return named;
  const role = item.getAttribute("role");
  const checked =
    item.getAttribute("data-checked") ??
    (role === "checkbox" ? item.getAttribute("aria-checked") : null);
  if (checked === "true") return "checked";
  return checked === "false" ? "unchecked" : null;
}

function itemLevelOf(item: Element, listDepth: number): number {
  const classIndent = /\bql-indent-(\d+)\b/.exec(item.className)?.[1];
  return Math.max(listDepth - 1, 0) + Number(classIndent ?? 0);
}

/** Quill puts an item that is deeper than its list inside items with no text. */
function isListWrapper(element: Element): boolean {
  const first = element.firstChild as Element | null;
  return (
    element.localName === "li" &&
    !element.hasAttribute("data-list") &&
    !element.previousElementSibling &&
    LISTS.has(first?.localName ?? "")
  );
}

function cssStyle(css: Map<string, string>, parent: TextStyle): TextStyle {
  if (!css.size) return parent;
  const style = { ...parent };
  const weight = css.get("font-weight");
  if (weight) {
    const number = Number(weight);
    if (weight === "bold" || weight === "bolder" || number >= 600)
      style.isBold = true;
    else if (
      weight === "normal" ||
      weight === "lighter" ||
      !Number.isNaN(number)
    )
      style.isBold = false;
  }
  const slant = css.get("font-style") ?? "";
  if (/^(italic|oblique)/.test(slant)) style.isItalic = true;
  else if (slant === "normal") style.isItalic = false;
  const lines = `${css.get("text-decoration")} ${css.get("text-decoration-line")}`;
  if (lines.includes("underline")) style.isUnderlined = true;
  if (lines.includes("line-through")) style.isStruck = true;
  const spacing = css.get("white-space") ?? css.get("white-space-collapse");
  if (/^(pre|pre-wrap|break-spaces|preserve)$/.test(spacing ?? "")) {
    style.keepsSpaces = true;
    style.keepsBreaks = true;
  } else if (/^(pre-line|preserve-breaks)$/.test(spacing ?? "")) {
    style.keepsSpaces = false;
    style.keepsBreaks = true;
  } else if (/^(normal|nowrap|collapse)$/.test(spacing ?? "")) {
    style.keepsSpaces = false;
    style.keepsBreaks = false;
  }
  return style;
}

function textFormats(style: TextStyle): Formats | undefined {
  const formats: Formats = {};
  if (style.isBold) formats.bold = true;
  if (style.isItalic) formats.italic = true;
  if (style.isUnderlined && !style.link) formats.underline = true;
  if (style.isStruck) formats.strike = true;
  if (style.isCode) formats.code = true;
  if (style.link) formats.link = style.link;
  if (style.highlight) formats.highlight = style.highlight;
  return Object.keys(formats).length ? formats : undefined;
}

function declarationsOf(element: Element): Map<string, string> {
  const declarations = new Map<string, string>();
  for (const declaration of (element.getAttribute("style") ?? "").split(";")) {
    const colon = declaration.indexOf(":");
    if (colon <= 0) continue;
    declarations.set(
      declaration.slice(0, colon).trim().toLowerCase(),
      declaration
        .slice(colon + 1)
        .replace(/!\s*important/i, "")
        .trim()
        .toLowerCase(),
    );
  }
  return declarations;
}

const lineOf = ({
  runs,
  kind,
}: {
  runs: Run[];
  kind: LineKind | null;
}): Line => ({
  runs,
  kind,
  formats: { ...kind?.formats },
});

/** Collapses spaces and line breaks as a browser does. */
class NoteText {
  private readonly lines: Line[] = [];
  private runs: Run[] = [];
  private space: Space | null = null;
  private isAtStart = true;

  /**
   * `isExact` keeps tabs, spaces at the end of a line, and the empty lines
   * before and after the text.
   */
  constructor(private readonly isExact: boolean) {}

  get lineCount() {
    return this.lines.length;
  }

  addCollapsed(text: string, formats?: Formats) {
    const spaces = this.isExact ? /([ \n\r\f]+)/ : /([ \t\n\r\f]+)/;
    text
      .replace(UNSEEN, "")
      .split(spaces)
      .forEach((part, index) => {
        if (!part) return;
        if (index % 2 === 0) {
          this.addSpace();
          this.add(part.replace(/\u00a0/g, " "), formats);
          return;
        }
        const hasText = this.runs.length > 0;
        if (!hasText && !this.isAtStart) return;
        this.space ??= { formats, isLeading: !hasText, hasBreak: false };
        if (/[\n\r\f]/.test(part)) this.space.hasBreak = true;
      });
  }

  /** `text` has no line break. */
  addKept(text: string, formats?: Formats) {
    this.addSpace();
    this.add(text.replace(UNSEEN, "").replace(/\u00a0/g, " "), formats);
  }

  private addSpace() {
    const space = this.space;
    this.space = null;
    if (space && !(space.isLeading && space.hasBreak))
      this.add(" ", space.formats);
  }

  private add(text: string, formats?: Formats) {
    if (!text) return;
    const last = this.runs.at(-1);
    if (last && last.formats === formats) last.text += text;
    else this.runs.push({ text, formats });
  }

  endLine(kind: LineKind | null) {
    this.isAtStart = false;
    this.space = null;
    if (!this.isExact && !kind?.formats["code-block"]) this.trimEnd();
    this.lines.push(lineOf({ runs: this.runs, kind }));
    this.runs = [];
  }

  endLineIfOpen(kind: LineKind | null) {
    if (this.runs.length) this.endLine(kind);
    this.isAtStart = false;
    this.space = null;
  }

  endCell(row: Row, firstCellLine: number) {
    const cell = this.lines.slice(firstCellLine);
    if (cell.length > 1 || cell.some((line) => line.kind !== row.kind)) {
      if (row.runs.length) this.lines.splice(firstCellLine, 0, lineOf(row));
      row.runs = [];
      row.tabs = 0;
      return;
    }
    this.lines.length = firstCellLine;
    const runs = cell[0]?.runs ?? [];
    if (runs.length) {
      if (row.tabs) row.runs.push({ text: "\t".repeat(row.tabs) });
      row.runs.push(...runs);
      row.tabs = 0;
    }
    if (row.runs.length) row.tabs += 1;
  }

  endRow(row: Row) {
    if (row.runs.length) this.lines.push(lineOf(row));
  }

  private trimEnd() {
    for (let last = this.runs.at(-1); last; last = this.runs.at(-1)) {
      last.text = last.text.replace(/[ \t]+$/, "");
      if (last.text) return;
      this.runs.pop();
    }
  }

  toDelta(): Delta {
    if (this.runs.length && this.space && !this.space.hasBreak) this.addSpace();
    const hasText = (line: Line) => line.runs.length > 0;
    const first = this.isExact ? 0 : this.lines.findIndex(hasText);
    const last =
      this.isExact || this.runs.length
        ? this.lines.length - 1
        : this.lines.findLastIndex(hasText);
    const text = new Delta();
    const lines = first < 0 ? [] : this.lines.slice(first, last + 1);
    for (const line of lines) {
      for (const run of line.runs) text.insert(run.text, run.formats);
      text.insert("\n", line.formats);
    }
    for (const run of this.runs) text.insert(run.text, run.formats);
    return text;
  }
}
