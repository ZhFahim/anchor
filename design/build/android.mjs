// Writes what the Android home screen widgets draw with: color resources for
// light and dark, the note palettes as resource ids, and Lucide icons as
// vector drawables.

const num = (n) => String(+(+n).toFixed(4));

const hex = (dtcg, v) => {
  const [r, g, b] = dtcg.rgb(v);
  const a = Math.round((v.alpha ?? 1) * 255);
  return `#${[a, r, g, b].map((x) => x.toString(16).padStart(2, "0")).join("").toUpperCase()}`;
};

// Resource name to token path.
const APP_COLORS = {
  widget_page: "color.app.page",
  widget_surface: "color.app.surface",
  widget_text: "color.app.text",
  widget_muted: "color.app.muted",
  widget_border: "color.app.border",
  widget_divider: "color.app.divider",
  widget_subtle: "color.app.subtle",
  widget_inverse: "color.app.inverse",
  widget_on_inverse: "color.app.onInverse",
  widget_accent: "color.accent.strong",
  widget_accent_ink: "color.accent.ink",
  widget_check_mark: "color.check.mark",
};
const NOTE_PARTS = ["bg", "border", "muted", "surface"];

const resName = (palette, part) => `widget_note_${palette}_${part}`;

export function androidColors({ dtcg, resolved, theme, notes, HEAD }) {
  const get = (path) => hex(dtcg, resolved[theme].get(path).value);
  const lines = [
    ...Object.entries(APP_COLORS).map(([name, path]) => `    <color name="${name}">${get(path)}</color>`),
    ...notes.flatMap((palette) =>
      NOTE_PARTS.map((part) => `    <color name="${resName(palette, part)}">${get(`color.note.${palette}.${part}`)}</color>`),
    ),
  ];
  return `<?xml version="1.0" encoding="utf-8"?>
<!-- ${HEAD} -->
<resources>
${lines.join("\n")}
</resources>
`;
}

export function kotlinPalettes({ notes, defaultPalette, HEAD }) {
  const camel = (s) => s.replace(/_(\w)/g, (_, c) => c.toUpperCase());
  return `// ${HEAD}

package com.zhfahim.anchor.widget

import com.zhfahim.anchor.R

/** A note color as color resources, each with a light and a dark value. */
data class NotePalette(val bg: Int, val border: Int, val muted: Int, val surface: Int)

object NotePalettes {
${notes.map((p) => `    private val ${camel(p)} = NotePalette(${NOTE_PARTS.map((part) => `R.color.${resName(p, part)}`).join(", ")})`).join("\n")}

    fun of(name: String?): NotePalette = when (name) {
${notes.map((p) => `        "${p}" -> ${camel(p)}`).join("\n")}
        else -> ${camel(defaultPalette)}
    }
}
`;
}

/** One Lucide icon as a vector drawable, white so a widget can tint it. */
export function androidIcon({ nodes, HEAD }) {
  const paths = nodes.map(([tag, a]) => pathData(tag, a));
  return `<?xml version="1.0" encoding="utf-8"?>
<!-- ${HEAD} -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
${paths
  .map(
    (d) => `    <path
        android:pathData="${d}"
        android:strokeColor="#FFFFFFFF"
        android:strokeWidth="2"
        android:strokeLineCap="round"
        android:strokeLineJoin="round" />`,
  )
  .join("\n")}
</vector>
`;
}

function pathData(tag, a) {
  const n = (k) => +(a[k] ?? 0);
  switch (tag) {
    case "path":
      return a.d;
    case "line":
      return `M${num(n("x1"))},${num(n("y1"))}L${num(n("x2"))},${num(n("y2"))}`;
    case "polyline":
    case "polygon": {
      const points = a.points.trim().split(/[\s,]+/).map(Number);
      const pairs = [];
      for (let i = 0; i < points.length; i += 2) pairs.push(`${num(points[i])},${num(points[i + 1])}`);
      return `M${pairs.join("L")}${tag === "polygon" ? "Z" : ""}`;
    }
    case "circle": {
      const [cx, cy, r] = [n("cx"), n("cy"), n("r")];
      return `M${num(cx - r)},${num(cy)}a${num(r)},${num(r)} 0 1,0 ${num(2 * r)},0a${num(r)},${num(r)} 0 1,0 ${num(-2 * r)},0`;
    }
    case "ellipse": {
      const [cx, cy, rx, ry] = [n("cx"), n("cy"), n("rx"), n("ry")];
      return `M${num(cx - rx)},${num(cy)}a${num(rx)},${num(ry)} 0 1,0 ${num(2 * rx)},0a${num(rx)},${num(ry)} 0 1,0 ${num(-2 * rx)},0`;
    }
    case "rect": {
      const [x, y, w, h] = [n("x"), n("y"), n("width"), n("height")];
      const r = Math.min(n("rx") || n("ry"), w / 2, h / 2);
      if (!r) return `M${num(x)},${num(y)}h${num(w)}v${num(h)}h${num(-w)}Z`;
      return (
        `M${num(x + r)},${num(y)}h${num(w - 2 * r)}a${num(r)},${num(r)} 0 0,1 ${num(r)},${num(r)}` +
        `v${num(h - 2 * r)}a${num(r)},${num(r)} 0 0,1 ${num(-r)},${num(r)}` +
        `h${num(-(w - 2 * r))}a${num(r)},${num(r)} 0 0,1 ${num(-r)},${num(-r)}` +
        `v${num(-(h - 2 * r))}a${num(r)},${num(r)} 0 0,1 ${num(r)},${num(-r)}Z`
      );
    }
    default:
      throw new Error(`No Android path for <${tag}>`);
  }
}
