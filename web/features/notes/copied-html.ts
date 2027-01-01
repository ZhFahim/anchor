const ELEMENT_NODE = 1;
const TEXT_NODE = 3;

const NON_CONTENT_TAGS = new Set([
  "script",
  "style",
  "noscript",
  "template",
  "button",
  "svg",
  "input",
  "textarea",
  "select",
]);

const NON_CONTENT_SELECTOR = [
  ".ql-ui",
  ".hl-paint",
  ".box",
  ".mk",
  ".copy",
  ".ck-fold",
  ".anchor-checklist-handle",
  ".hl-bubble",
  ".lb",
  ".tb",
  ".ro-bar",
  ".em-start",
  ".ed-head",
  ".hs-top",
  ".hs-legend",
  ".hs-side",
  ".fold",
].join(", ");

const INLINE_FORMAT_TAGS = new Set([
  "strong",
  "b",
  "em",
  "i",
  "u",
  "ins",
  "s",
  "strike",
  "del",
  "code",
  "mark",
  "a",
]);

const HEADING_TAGS = new Set(["h1", "h2", "h3", "h4", "h5", "h6"]);
const LIST_TAGS = new Set(["ol", "ul"]);
const BLOCK_TAGS = new Set([
  "p",
  "div",
  "li",
  "blockquote",
  "pre",
  "ol",
  "ul",
  "table",
  "tr",
  "td",
  "th",
  "article",
  "section",
  "header",
  "footer",
  "main",
  "nav",
  "aside",
  "figure",
  "figcaption",
  "dl",
  "dt",
  "dd",
  ...HEADING_TAGS,
]);
const VOID_CONTENT_TAGS = new Set(["br", "hr", "td", "th"]);
const BLOCK_DISPLAYS = new Set([
  "block",
  "flow-root",
  "flex",
  "grid",
  "table",
  "list-item",
]);
const BLOCKIFYING_PARENT_DISPLAYS = new Set([
  "flex",
  "inline-flex",
  "grid",
  "inline-grid",
]);
const PRESERVED_WHITE_SPACE = new Set([
  "pre",
  "pre-wrap",
  "break-spaces",
  "pre-line",
]);
const SEMANTIC_CLASS_PATTERN = /^(?:hl|ql-indent-\d+)$/;

export interface ClipboardCopyEvent {
  defaultPrevented: boolean;
  target: EventTarget | null;
  clipboardData: Pick<DataTransfer, "setData"> | null;
  preventDefault(): void;
}

type WalkState = {
  invisible: boolean;
  unselectable: boolean;
  inheritedWs: string;
};

function isTextInputTarget(target: EventTarget | null): boolean {
  if (!target || typeof target !== "object") return false;
  const node = target as {
    nodeType?: number;
    localName?: string;
    parentElement?: Element | null;
    closest?: (selector: string) => Element | null;
  };
  const el =
    node.nodeType === ELEMENT_NODE ? (node as Element) : node.parentElement;
  if (!el) return false;
  if (el.localName === "input" || el.localName === "textarea") return true;
  return typeof el.closest === "function"
    ? el.closest("input, textarea") !== null
    : false;
}

function isExcludedElement(el: Element): boolean {
  if (NON_CONTENT_TAGS.has(el.localName) || el.hasAttribute("hidden"))
    return true;
  return typeof el.matches === "function" && el.matches(NON_CONTENT_SELECTOR);
}

function readUserSelect(style: CSSStyleDeclaration): string {
  return (
    style.userSelect ||
    style.getPropertyValue("-webkit-user-select") ||
    ""
  ).trim();
}

function resolveVisibility(
  style: CSSStyleDeclaration | null,
  inherited: { invisible: boolean; unselectable: boolean },
): { invisible: boolean; unselectable: boolean } {
  if (!style) return inherited;
  let invisible = inherited.invisible;
  if (style.visibility === "hidden" || style.visibility === "collapse")
    invisible = true;
  else if (style.visibility === "visible") invisible = false;

  let unselectable = inherited.unselectable;
  const select = readUserSelect(style);
  if (select === "none") unselectable = true;
  else if (select === "text" || select === "all" || select === "contain")
    unselectable = false;

  return { invisible, unselectable };
}

function isNormalFlowBlockInline(
  el: Element,
  style: CSSStyleDeclaration | null,
  view: Window | null,
): boolean {
  if (
    !style ||
    BLOCK_TAGS.has(el.localName) ||
    !BLOCK_DISPLAYS.has(style.display)
  ) {
    return false;
  }
  if (style.position === "absolute" || style.position === "fixed") return false;
  if (style.float && style.float !== "none") return false;
  const parentDisplay = el.parentElement
    ? (view?.getComputedStyle(el.parentElement)?.display ?? "")
    : "";
  return !BLOCKIFYING_PARENT_DISPLAYS.has(parentDisplay);
}

function isBlockElement(el: Element): boolean {
  return (
    BLOCK_TAGS.has(el.localName) ||
    (el.getAttribute("style")?.includes("display: block") ?? false)
  );
}

function isSingleBrBlock(el: Element): boolean {
  return (
    el.childNodes.length === 1 &&
    el.firstChild?.nodeType === ELEMENT_NODE &&
    (el.firstChild as Element).localName === "br"
  );
}

function extractPlainText(container: Element): string {
  const lines: string[] = [];
  let current = "";
  let hasCurrent = false;

  const flush = () => {
    if (hasCurrent) {
      lines.push(current);
      current = "";
      hasCurrent = false;
    }
  };

  const walk = (node: Node) => {
    if (node.nodeType === TEXT_NODE) {
      current += (node as Text).data;
      hasCurrent = true;
      return;
    }
    if (node.nodeType !== ELEMENT_NODE) return;
    const el = node as Element;
    if (el.localName === "br") {
      lines.push(current);
      current = "";
      hasCurrent = false;
      return;
    }
    if (isBlockElement(el)) {
      flush();
      if (isSingleBrBlock(el)) {
        lines.push("");
        return;
      }
      for (const child of el.childNodes) walk(child);
      flush();
      return;
    }
    for (const child of el.childNodes) walk(child);
  };

  for (const child of container.childNodes) walk(child);
  flush();
  return lines.join("\n");
}

function cleanClonedElement(
  el: Element,
  source: Element,
  opts?: { whiteSpace?: string; display?: string },
) {
  el.removeAttribute("style");
  el.removeAttribute("contenteditable");
  el.removeAttribute("id");
  el.removeAttribute("color");
  el.removeAttribute("bgcolor");
  const rawClass = el.getAttribute("class");
  if (rawClass !== null) {
    const kept = rawClass
      .split(/\s+/)
      .filter((token) => SEMANTIC_CLASS_PATTERN.test(token));
    if (kept.length) el.setAttribute("class", kept.join(" "));
    else el.removeAttribute("class");
  }
  if (el.localName === "a" && el.hasAttribute("href")) {
    const resolvedHref = (source as HTMLAnchorElement).href;
    if (typeof resolvedHref === "string" && resolvedHref) {
      el.setAttribute("href", resolvedHref);
    }
  }
  const styles: string[] = [];
  if (opts?.display) styles.push(`display: ${opts.display}`);
  if (opts?.whiteSpace) styles.push(`white-space: ${opts.whiteSpace}`);
  if (styles.length) el.setAttribute("style", styles.join("; "));
}

function hasDirectChildMatching(
  container: Element,
  predicate: (el: Element) => boolean,
): boolean {
  for (const child of container.childNodes) {
    if (child.nodeType === ELEMENT_NODE && predicate(child as Element))
      return true;
  }
  return false;
}

function rangeIntersectsNode(range: Range, node: Node): boolean {
  if (node.contains(range.commonAncestorContainer)) return true;
  return typeof range.intersectsNode === "function"
    ? range.intersectsNode(node)
    : false;
}

function closestBlockElement(range: Range, boundary: Element): Element | null {
  let el: Element | null =
    range.commonAncestorContainer.nodeType === ELEMENT_NODE
      ? (range.commonAncestorContainer as Element)
      : range.commonAncestorContainer.parentElement;
  while (el && el !== boundary) {
    if (BLOCK_TAGS.has(el.localName)) return el;
    el = el.parentElement;
  }
  return null;
}

function inspectAncestors(
  el: Element | null,
  view: Window | null,
): { excluded: boolean; invisible: boolean; unselectable: boolean } {
  const chain: Element[] = [];
  for (let cur = el; cur; cur = cur.parentElement) chain.push(cur);
  chain.reverse();
  let state = { invisible: false, unselectable: false };
  for (const ancestor of chain) {
    if (isExcludedElement(ancestor)) return { excluded: true, ...state };
    const style = view?.getComputedStyle(ancestor) ?? null;
    if (style?.display === "none") return { excluded: true, ...state };
    state = resolveVisibility(style, state);
  }
  return { excluded: false, ...state };
}

function hasWrappedPreAncestor(
  el: Element | null,
  boundary: Element,
  doc: Document,
): boolean {
  for (
    let cur = el;
    cur && cur !== boundary && cur !== doc.body && cur !== doc.documentElement;
    cur = cur.parentElement
  ) {
    if (cur.localName === "pre") return true;
  }
  return false;
}

function cloneNodeInRange(
  node: Node,
  range: Range,
  view: Window | null,
  doc: Document,
  state: WalkState,
): Node | null {
  if (typeof range.intersectsNode === "function" && !range.intersectsNode(node))
    return null;

  if (node.nodeType === TEXT_NODE) {
    if (state.invisible || state.unselectable) return null;
    const data = (node as Text).data;
    const start = node === range.startContainer ? range.startOffset : 0;
    const end = node === range.endContainer ? range.endOffset : data.length;
    const slice = data.slice(start, end);
    return slice ? doc.createTextNode(slice) : null;
  }

  if (node.nodeType !== ELEMENT_NODE) return null;
  const el = node as Element;
  if (isExcludedElement(el)) return null;
  const style = view?.getComputedStyle(el) ?? null;
  if (style?.display === "none") return null;

  const vis = resolveVisibility(style, state);
  const tag = el.localName;
  const liveWs = style?.whiteSpace ?? "";
  let wsToSet: string | undefined;
  let nextInheritedWs = "normal";
  if (tag === "pre") {
    nextInheritedWs = PRESERVED_WHITE_SPACE.has(liveWs) ? liveWs : "pre";
  } else if (PRESERVED_WHITE_SPACE.has(liveWs)) {
    if (liveWs !== state.inheritedWs) wsToSet = liveWs;
    nextInheritedWs = liveWs;
  } else if (PRESERVED_WHITE_SPACE.has(state.inheritedWs)) {
    wsToSet = "normal";
  }
  const displayToSet = isNormalFlowBlockInline(el, style, view)
    ? "block"
    : undefined;

  if (el.childNodes.length === 0) {
    if (vis.invisible || vis.unselectable || !VOID_CONTENT_TAGS.has(tag))
      return null;
    const clone = el.cloneNode(false) as Element;
    cleanClonedElement(clone, el);
    return clone;
  }

  const nextState: WalkState = { ...vis, inheritedWs: nextInheritedWs };
  const first = el === range.startContainer ? range.startOffset : 0;
  const last =
    el === range.endContainer ? range.endOffset : el.childNodes.length;
  const children: Node[] = [];
  for (let i = first; i < last; i++) {
    const child = cloneNodeInRange(
      el.childNodes[i],
      range,
      view,
      doc,
      nextState,
    );
    if (child) children.push(child);
  }
  if (children.length === 0) return null;

  const clone = el.cloneNode(false) as Element;
  cleanClonedElement(clone, el, {
    whiteSpace: wsToSet,
    display: displayToSet,
  });
  clone.append(...children);
  return clone;
}

function serializeRangeInternal(
  range: Range,
  boundary: Element,
  wrapBlockIfInline = false,
): { html: string; text: string } {
  const doc = boundary.ownerDocument;
  const view = doc.defaultView;
  const common = range.commonAncestorContainer;
  const commonEl =
    common.nodeType === ELEMENT_NODE
      ? (common as Element)
      : common.parentElement;
  const ancestorState = inspectAncestors(commonEl, view);
  if (ancestorState.excluded) return { html: "", text: "" };

  const commonWs = commonEl
    ? (view?.getComputedStyle(commonEl)?.whiteSpace ?? "")
    : "";
  const insidePre = hasWrappedPreAncestor(commonEl, boundary, doc);
  const baseState: WalkState = {
    invisible: ancestorState.invisible,
    unselectable: ancestorState.unselectable,
    inheritedWs: insidePre
      ? PRESERVED_WHITE_SPACE.has(commonWs)
        ? commonWs
        : "pre"
      : "normal",
  };

  const container = doc.createElement("div");
  if (common.nodeType === TEXT_NODE) {
    const cloned = cloneNodeInRange(common, range, view, doc, baseState);
    if (cloned) container.append(cloned);
  } else {
    const first = common === range.startContainer ? range.startOffset : 0;
    const last =
      common === range.endContainer
        ? range.endOffset
        : common.childNodes.length;
    for (let i = first; i < last; i++) {
      const child = cloneNodeInRange(
        common.childNodes[i],
        range,
        view,
        doc,
        baseState,
      );
      if (child) container.append(child);
    }
  }
  if (!container.hasChildNodes()) return { html: "", text: "" };

  let wrappedInPre = false;
  let wrappedInBlock = hasDirectChildMatching(container, (el) =>
    BLOCK_TAGS.has(el.localName),
  );
  let ancestor = commonEl;
  while (
    ancestor &&
    ancestor !== boundary &&
    ancestor !== doc.body &&
    ancestor !== doc.documentElement
  ) {
    const tag = ancestor.localName;
    const shouldWrap =
      INLINE_FORMAT_TAGS.has(tag) ||
      HEADING_TAGS.has(tag) ||
      tag === "blockquote" ||
      tag === "pre" ||
      (LIST_TAGS.has(tag) &&
        hasDirectChildMatching(container, (el) => el.localName === "li")) ||
      (wrapBlockIfInline && !wrappedInBlock && (tag === "p" || tag === "li"));
    if (shouldWrap) {
      const wrapper = ancestor.cloneNode(false) as Element;
      cleanClonedElement(wrapper, ancestor);
      wrapper.append(...container.childNodes);
      container.append(wrapper);
      if (tag === "pre") wrappedInPre = true;
      if (BLOCK_TAGS.has(tag)) wrappedInBlock = true;
    }
    ancestor = ancestor.parentElement;
  }

  if (!wrappedInPre && PRESERVED_WHITE_SPACE.has(commonWs)) {
    const needsWs = [...container.childNodes].some(
      (n) =>
        n.nodeType === TEXT_NODE ||
        (n.nodeType === ELEMENT_NODE &&
          !(n as Element).getAttribute("style")?.includes("white-space")),
    );
    if (needsWs) {
      if (
        container.childNodes.length === 1 &&
        container.firstChild?.nodeType === ELEMENT_NODE
      ) {
        const firstEl = container.firstChild as Element;
        const existingStyle = firstEl.getAttribute("style");
        firstEl.setAttribute(
          "style",
          existingStyle
            ? `${existingStyle}; white-space: ${commonWs}`
            : `white-space: ${commonWs}`,
        );
      } else {
        const span = doc.createElement("span");
        span.setAttribute("style", `white-space: ${commonWs}`);
        span.append(...container.childNodes);
        container.append(span);
      }
    }
  }

  return { html: container.innerHTML, text: extractPlainText(container) };
}

export function serializeRangeToCleanHtml(
  range: Range,
  boundary: Element,
  wrapBlockIfInline = false,
): string {
  return serializeRangeInternal(range, boundary, wrapBlockIfInline).html;
}

/**
 * Intercepts native copy events intersecting the note article so Chromium and
 * WebKit do not embed dark-theme computed colors into clipboard HTML, while
 * preserving semantic formatting, highlights, headings, whitespace, and
 * Firefox multi-range selections.
 */
export function copyCleanSelection(
  event: ClipboardCopyEvent,
  boundary: Element,
): boolean {
  if (event.defaultPrevented || !event.clipboardData) return false;
  if (isTextInputTarget(event.target)) return false;
  const selection = boundary.ownerDocument.defaultView?.getSelection();
  if (!selection || selection.isCollapsed || selection.rangeCount === 0)
    return false;

  const ranges: Range[] = [];
  let intersects = false;
  for (let i = 0; i < selection.rangeCount; i++) {
    const range = selection.getRangeAt(i);
    if (range.collapsed) continue;
    ranges.push(range);
    if (!intersects && rangeIntersectsNode(range, boundary)) intersects = true;
  }
  if (!intersects || ranges.length === 0) return false;

  const wrapBlocks =
    ranges.length > 1 &&
    new Set(ranges.map((r) => closestBlockElement(r, boundary))).size > 1;
  const serialized = ranges
    .map((range) => serializeRangeInternal(range, boundary, wrapBlocks))
    .filter((part) => part.html);
  const html = serialized.map((part) => part.html).join("");
  const text = serialized.map((part) => part.text).join(wrapBlocks ? "\n" : "");
  if (!html || !text) return false;

  event.preventDefault();
  event.clipboardData.setData("text/plain", text);
  event.clipboardData.setData("text/html", html);
  return true;
}
