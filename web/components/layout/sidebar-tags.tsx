"use client";

import {
  type Announcements,
  closestCenter,
  DndContext,
  type DragEndEvent,
  KeyboardSensor,
  MouseSensor,
  TouchSensor,
  useSensor,
  useSensors,
} from "@dnd-kit/core";
import {
  restrictToFirstScrollableAncestor,
  restrictToVerticalAxis,
} from "@dnd-kit/modifiers";
import {
  arrayMove,
  SortableContext,
  sortableKeyboardCoordinates,
  useSortable,
  verticalListSortingStrategy,
} from "@dnd-kit/sortable";
import { CSS } from "@dnd-kit/utilities";
import * as MenuPrimitive from "@radix-ui/react-dropdown-menu";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { ArrowDownUp, Check } from "lucide-react";
import { useTranslations } from "next-intl";
import type * as React from "react";
import { IconButton } from "@/components/ui/button";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuLabel,
  DropdownMenuTrigger,
  menuItem,
} from "@/components/ui/dropdown-menu";
import { toast } from "@/components/ui/toast";
import { Tip } from "@/components/ui/tooltip";
import {
  type PositionChange,
  planPositions,
  withPositions,
} from "@/features/ordering";
import { type TagOrder, usePreferencesStore } from "@/features/preferences";
import { REORDER_MUTATION_KEY } from "@/features/sync";
import { setTagPositions, type Tag, useTagOrder } from "@/features/tags";
import { suppressNextClick } from "@/lib/suppress-click";
import { useHoldRing } from "@/lib/use-hold-ring";
import { cn } from "@/lib/utils";

const MODIFIERS = [restrictToVerticalAxis, restrictToFirstScrollableAncestor];

interface TagOrderWrite {
  changes: PositionChange[];
  /** The order this write switched away from, to go back to if it fails. */
  switchedFrom?: TagOrder | null;
}

/** The write that puts the tags back where they were. */
const reverse = ({ changes }: TagOrderWrite): TagOrderWrite => ({
  changes: changes.map(({ id, position, previous }) => ({
    id,
    position: previous,
    previous: position,
  })),
});

/**
 * Tags in the sidebar can be dragged into the person's own order. The first
 * drag while the list is sorted by name switches it to Custom order.
 */
export function SortableTags({
  tags,
  children,
}: {
  /** In the order shown. */
  tags: Tag[];
  children: React.ReactNode;
}) {
  const t = useTranslations();
  const queryClient = useQueryClient();
  const tagOrder = useTagOrder();
  const setTagOrder = usePreferencesStore((s) => s.setTagOrder);
  useHoldRing("[data-row^='tag:']");
  const nameOf = (id: string | number) =>
    tags.find((tag) => tag.id === id)?.name ?? "";
  const positionOf = (id: string | number) =>
    tags.findIndex((tag) => tag.id === id) + 1;

  const sensors = useSensors(
    useSensor(MouseSensor, { activationConstraint: { distance: 6 } }),
    useSensor(TouchSensor, {
      activationConstraint: { delay: 250, tolerance: 8 },
    }),
    useSensor(KeyboardSensor, {
      coordinateGetter: sortableKeyboardCoordinates,
      keyboardCodes: {
        start: ["Space"],
        cancel: ["Escape"],
        end: ["Space", "Enter"],
      },
    }),
  );

  const showInCache = ({ changes }: TagOrderWrite) =>
    queryClient.setQueryData<Tag[]>(["tags"], (cached) =>
      cached ? withPositions(cached, changes) : cached,
    );

  const save = useMutation({
    mutationKey: REORDER_MUTATION_KEY,
    scope: { id: "tag-order" },
    mutationFn: ({ changes }: TagOrderWrite) =>
      setTagPositions(changes.map(({ id, position }) => ({ id, position }))),
    onError: (_, write) => {
      showInCache(reverse(write));
      // The first drag's order never saved, so Custom would show a stale order.
      // Read the order now: this callback is from the render that saved.
      const { order } = usePreferencesStore.getState().tags;
      if (write.switchedFrom !== undefined && order === "custom") {
        setTagOrder(write.switchedFrom);
      }
      toast.error(t("navTagOrderSaveFailed"));
    },
    onSettled: () => {
      if (queryClient.isMutating({ mutationKey: REORDER_MUTATION_KEY }) <= 1)
        void queryClient.invalidateQueries({ queryKey: ["tags"] });
    },
  });

  const write = (order: TagOrderWrite) => {
    void queryClient.cancelQueries({ queryKey: ["tags"] });
    showInCache(order);
    save.mutate(order);
  };

  const onDragEnd = ({ active, over }: DragEndEvent) => {
    navigator.vibrate?.(10);
    suppressNextClick();
    if (!over || active.id === over.id) return;
    const from = tags.findIndex((tag) => tag.id === active.id);
    const to = tags.findIndex((tag) => tag.id === over.id);
    if (from < 0 || to < 0) return;
    const ordered = arrayMove(tags, from, to);
    // The stored choice, which may be null (follow the tags), not the one shown.
    const switchedFrom =
      tagOrder === "custom"
        ? undefined
        : usePreferencesStore.getState().tags.order;
    const changes = planPositions(ordered, String(active.id), {
      placeAll: switchedFrom !== undefined,
    });
    const order: TagOrderWrite = { changes, switchedFrom };
    write(order);
    if (switchedFrom === undefined) return;
    setTagOrder("custom");
    toast.success(t("navTagsCustomOrderOn"), {
      undo: () => {
        setTagOrder(switchedFrom);
        write(reverse(order));
      },
    });
  };

  const announcements: Announcements = {
    onDragStart: ({ active }) =>
      t("navTagPickedUp", { name: nameOf(active.id) }),
    onDragOver: ({ active, over }) =>
      over
        ? t("navTagAt", {
            name: nameOf(active.id),
            position: positionOf(over.id),
            total: tags.length,
          })
        : undefined,
    onDragEnd: ({ active, over }) =>
      over
        ? t("navTagDroppedAt", {
            name: nameOf(active.id),
            position: positionOf(over.id),
            total: tags.length,
          })
        : t("navTagDropped", { name: nameOf(active.id) }),
    onDragCancel: ({ active }) =>
      t("navTagMoveCancelled", { name: nameOf(active.id) }),
  };

  return (
    <DndContext
      id="sidebar-tags"
      sensors={sensors}
      collisionDetection={closestCenter}
      modifiers={MODIFIERS}
      onDragStart={() => navigator.vibrate?.(10)}
      onDragEnd={onDragEnd}
      accessibility={{
        announcements,
        screenReaderInstructions: {
          draggable: t("navTagDragHelp"),
        },
      }}
    >
      <SortableContext
        items={tags.map((tag) => tag.id)}
        strategy={verticalListSortingStrategy}
      >
        {children}
      </SortableContext>
    </DndContext>
  );
}

/** Spread `handle` on the row's link: it gets keyboard focus for moving. */
export function useSortableTag(id: string, disabled: boolean) {
  const {
    setNodeRef,
    setActivatorNodeRef,
    listeners,
    attributes,
    transform,
    transition,
    isDragging,
  } = useSortable({ id, disabled });
  return {
    isDragging,
    ref: setNodeRef,
    style: {
      transform: CSS.Translate.toString(transform),
      transition,
    } as React.CSSProperties,
    listeners,
    handle: {
      ref: setActivatorNodeRef,
      "aria-roledescription": attributes["aria-roledescription"],
      "aria-describedby": attributes["aria-describedby"],
    },
  };
}

/** Gives one row its drag props. */
export function SortableTagRow({
  id,
  disabled,
  children,
}: {
  id: string;
  disabled: boolean;
  children: (sortable: ReturnType<typeof useSortableTag>) => React.ReactNode;
}) {
  return children(useSortableTag(id, disabled));
}

/** The Tags heading's menu: Custom order or by name. */
export function TagOrderMenu({
  onOpenChange,
}: {
  onOpenChange?: (open: boolean) => void;
}) {
  const t = useTranslations();
  const tagOrder = useTagOrder();
  const setTagOrder = usePreferencesStore((s) => s.setTagOrder);
  return (
    <DropdownMenu onOpenChange={onOpenChange}>
      <Tip label={t("navSortTags")}>
        <DropdownMenuTrigger asChild>
          <IconButton size="sm" label={t("navSortTags")}>
            <ArrowDownUp />
          </IconButton>
        </DropdownMenuTrigger>
      </Tip>
      <DropdownMenuContent className="w-52" align="end">
        <DropdownMenuLabel>{t("navSortTags")}</DropdownMenuLabel>
        <MenuPrimitive.RadioGroup
          value={tagOrder}
          onValueChange={(value) => setTagOrder(value as TagOrder)}
        >
          {(
            [
              ["custom", "navTagOrderCustom"],
              ["name", "navTagOrderName"],
            ] as const
          ).map(([value, label]) => (
            <MenuPrimitive.RadioItem
              key={value}
              value={value}
              className={cn(menuItem, "data-[state=checked]:font-semibold")}
            >
              {t(label)}
              <MenuPrimitive.ItemIndicator className="ml-auto inline-flex">
                <Check aria-hidden className="size-4 text-accent-strong" />
              </MenuPrimitive.ItemIndicator>
            </MenuPrimitive.RadioItem>
          ))}
        </MenuPrimitive.RadioGroup>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
