import { bodyOf, HttpClient } from '../http';
import { PNG_1PX } from '../fixtures';
import type { AttachmentOnWire } from '../wire';

export class AttachmentsApi {
  constructor(private readonly http: HttpClient) {}

  uploadRequest(noteId: string, filename = 'pixel.png', file = PNG_1PX) {
    return this.http
      .post(`/api/notes/${noteId}/attachments`)
      .attach('file', file, { filename, contentType: 'image/png' });
  }

  async upload(noteId: string, filename?: string): Promise<AttachmentOnWire> {
    const res = await this.uploadRequest(noteId, filename).expect(201);
    return bodyOf<AttachmentOnWire>(res);
  }

  async copy(
    noteId: string,
    body: { attachmentId: string; id?: string },
  ): Promise<AttachmentOnWire> {
    const res = await this.http
      .post(`/api/notes/${noteId}/attachments/copy`)
      .send(body)
      .expect(201);
    return bodyOf<AttachmentOnWire>(res);
  }

  async remove(noteId: string, id: string): Promise<void> {
    await this.http
      .delete(`/api/notes/${noteId}/attachments/${id}`)
      .expect(200);
  }

  async list(noteId: string): Promise<AttachmentOnWire[]> {
    const res = await this.http
      .get(`/api/notes/${noteId}/attachments`)
      .expect(200);
    return bodyOf<AttachmentOnWire[]>(res);
  }
}
