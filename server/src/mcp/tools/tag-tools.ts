import { z } from 'zod';
import { cleanTagName, findTag } from './note-format';
import { defineTool, ToolError } from './tool';

const TAG_NAME_MAX_LENGTH = 50;

const tagName = z.string().min(1).max(TAG_NAME_MAX_LENGTH);

export const listTags = defineTool({
  name: 'list_tags',
  title: 'List tags',
  description: "List the person's tags and how many notes each one is on.",
  input: {},
  writes: false,
  async run(_input, context) {
    const tags = await context.tags.findAll(context.userId);
    if (tags.length === 0) return 'There are no tags.';
    return tags
      .map((tag) => {
        const count = tag._count.notes;
        return `- ${tag.name} (${count} note${count === 1 ? '' : 's'})`;
      })
      .join('\n');
  },
});

export const createTag = defineTool({
  name: 'create_tag',
  title: 'Create a tag',
  description:
    'Create a tag. create_note and organize_note create missing tags on their own, so this is only needed for a tag with no notes yet.',
  input: { name: tagName.describe('The name of the new tag.') },
  writes: true,
  async run(input, context) {
    const name = cleanTagName(input.name);
    if (!name) throw new ToolError('The tag needs a name.');
    const tag = await context.tags.create(context.userId, { name });
    return `Created the tag "${tag.name}".`;
  },
});

export const renameTag = defineTool({
  name: 'rename_tag',
  title: 'Rename a tag',
  description: 'Give a tag a new name. Its notes keep the tag.',
  input: {
    tag: tagName.describe('The current name of the tag.'),
    new_name: tagName.describe('The new name.'),
  },
  writes: true,
  async run(input, context) {
    const name = cleanTagName(input.new_name);
    if (!name) throw new ToolError('The tag needs a name.');
    const tag = await findTag(context, input.tag);
    await context.tags.update(context.userId, tag.id, { name });
    return `Renamed the tag "${tag.name}" to "${name}".`;
  },
});

export const deleteTag = defineTool({
  name: 'delete_tag',
  title: 'Delete a tag',
  description:
    'Delete a tag and take it off every note. The notes themselves are kept. This cannot be undone, so ask the person first.',
  input: { tag: tagName.describe('The name of the tag.') },
  writes: true,
  isDestructive: true,
  async run(input, context) {
    const tag = await findTag(context, input.tag);
    await context.tags.remove(context.userId, tag.id);
    return `Deleted the tag "${tag.name}".`;
  },
});
