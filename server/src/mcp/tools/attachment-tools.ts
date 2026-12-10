import { Readable } from 'stream';
import { buffer } from 'stream/consumers';
import { z } from 'zod';
import { AttachmentType } from '../../generated/prisma/enums';
import {
  MCP_IMAGE_VIEW_MAX_BYTES,
  MCP_UPLOAD_MAX_BYTES,
} from '../mcp.constants';
import { sizeOf } from './note-format';
import { defineTool, ToolError } from './tool';

const MIME_BY_EXTENSION: Record<string, string> = {
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
  gif: 'image/gif',
  mp3: 'audio/mpeg',
  wav: 'audio/wav',
  m4a: 'audio/mp4',
  ogg: 'audio/ogg',
  aac: 'audio/aac',
  webm: 'audio/webm',
};

const noteId = z.string().min(1).describe('The id of the note.');

export const getAttachment = defineTool({
  name: 'get_attachment',
  title: 'Look at an attachment',
  description:
    'Get a picture attached to a note so you can look at it. Other files, and very large pictures, are only described. Attachment ids come from get_note.',
  input: {
    note_id: noteId,
    attachment_id: z.string().min(1).describe('The id of the attachment.'),
  },
  writes: false,
  async run(input, context) {
    const { stream, attachment } = await context.attachments.serveFile(
      context.userId,
      input.note_id,
      input.attachment_id,
    );
    const about = `${attachment.originalFilename} (${attachment.mimeType}, ${sizeOf(attachment.fileSize)})`;
    if (
      attachment.type !== AttachmentType.image ||
      attachment.fileSize > MCP_IMAGE_VIEW_MAX_BYTES
    ) {
      stream.destroy();
      return `${about}. It cannot be shown here; the person can open it in Anchor.`;
    }
    const bytes = await buffer(stream);
    return [
      { type: 'text', text: about },
      {
        type: 'image',
        data: bytes.toString('base64'),
        mimeType: attachment.mimeType,
      },
    ];
  },
});

export const addAttachment = defineTool({
  name: 'add_attachment',
  title: 'Attach a file to a note',
  description: `Attach a picture or an audio file to a note. Send the file's bytes as base64. Up to ${sizeOf(MCP_UPLOAD_MAX_BYTES)}; pictures may be JPEG, PNG, WebP or GIF, audio MP3, WAV, M4A, OGG, AAC or WebM.`,
  input: {
    note_id: noteId,
    filename: z
      .string()
      .min(1)
      .max(255)
      .describe('The file name with its extension, like "receipt.png".'),
    data: z
      .string()
      .min(1)
      .describe('The file as base64, with no line breaks.'),
    mime_type: z
      .string()
      .max(100)
      .optional()
      .describe(
        'The file type, like "image/png". Worked out from the name when left out.',
      ),
  },
  writes: true,
  async run(input, context) {
    if (!/^[A-Za-z0-9+/]+={0,2}$/.test(input.data)) {
      throw new ToolError(
        'data must be the file as base64, with no line breaks.',
      );
    }
    const bytes = Buffer.from(input.data, 'base64');
    if (bytes.length > MCP_UPLOAD_MAX_BYTES) {
      throw new ToolError(
        `The file is too large to send this way (limit ${sizeOf(MCP_UPLOAD_MAX_BYTES)}). The person can attach it in Anchor.`,
      );
    }
    const filename = input.filename.replace(/^.*[\\/]/, '');
    const extension = filename.split('.').pop()?.toLowerCase() ?? '';
    const mimetype =
      input.mime_type?.trim().toLowerCase() ||
      MIME_BY_EXTENSION[extension] ||
      'application/octet-stream';

    const saved = await context.attachments.upload(
      context.userId,
      input.note_id,
      {
        fieldname: 'file',
        originalname: filename,
        encoding: '7bit',
        mimetype,
        size: bytes.length,
        buffer: bytes,
        stream: Readable.from(bytes),
        destination: '',
        filename,
        path: '',
      },
    );
    return `Attached ${filename} (${sizeOf(bytes.length)}). Attachment id: ${saved.id}.`;
  },
});
