import {
  FOREIGN_EMBED_FORMAT,
  type ForeignEmbedValue,
} from "./quill-foreign-embeds";

const KEY_ATTRIBUTE = "data-foreign-key";
const VALUE_ATTRIBUTE = "data-foreign-value";

type QuillStatic = {
  import: (path: string) => unknown;
  register: (target: unknown, overwrite?: boolean) => void;
};

let registered = false;

export function registerForeignEmbedBlot(Quill: QuillStatic) {
  if (registered) return;
  registered = true;
  const Embed = Quill.import("blots/embed") as {
    new (...args: never[]): object;
    create(value: unknown): HTMLElement;
  };
  class ForeignEmbed extends Embed {
    static blotName = FOREIGN_EMBED_FORMAT;
    static tagName = "SPAN";
    static className = "anchor-foreign-embed";

    static create(value: ForeignEmbedValue) {
      // biome-ignore lint/complexity/noThisInStatic: Parchment's create reads this.tagName
      const node = super.create(value);
      node.setAttribute(KEY_ATTRIBUTE, value?.key ?? "");
      node.setAttribute(VALUE_ATTRIBUTE, JSON.stringify(value?.value ?? null));
      return node;
    }

    static value(node: HTMLElement): ForeignEmbedValue {
      let value: unknown = null;
      try {
        value = JSON.parse(node.getAttribute(VALUE_ATTRIBUTE) ?? "null");
      } catch {}
      return { key: node.getAttribute(KEY_ATTRIBUTE) ?? "", value };
    }
  }
  Quill.register(ForeignEmbed, true);
}
