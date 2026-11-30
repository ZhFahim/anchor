"use client";

import { cn } from "@/lib/utils";
import { deltaToBlocks } from "../note-blocks";
import { NoteBody } from "./note-body";

export interface NoteViewerProps {
  title: string;
  content: string | null | undefined;
  state?: string;
  isArchived?: boolean;
  updatedAt?: string;
  className?: string;
}

/**
 * Canonical read-only renderer for a note's Quill Delta, shared by the in-app
 * views and the embedded MCP App viewer. Delegates to `NoteBody` (the same
 * block renderer the app uses) so the markup lives in one place and renders
 * lists, headings, code, links and highlights faithfully.
 */
export function NoteViewer({
  title,
  content,
  state,
  isArchived,
  updatedAt,
  className,
}: NoteViewerProps) {
  const blocks = deltaToBlocks(content);
  return (
    <div className={cn("flex flex-col gap-2", className)}>
      <h1 className="text-lg font-semibold">{title || "(untitled)"}</h1>
      {(state || updatedAt || isArchived) && (
        <div className="text-xs text-muted-foreground">
          {state ?? "active"}
          {isArchived ? ", archived" : ""}
          {updatedAt ? ` · ${updatedAt}` : ""}
        </div>
      )}
      <NoteBody blocks={blocks} variant="full" />
    </div>
  );
}
