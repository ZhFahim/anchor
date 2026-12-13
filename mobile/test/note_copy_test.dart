import 'dart:convert';
import 'dart:io';

import 'package:anchor/core/database/app_database.dart';
import 'package:anchor/features/auth/domain/user.dart';
import 'package:anchor/features/notes/data/repository/attachment_file_provider.dart';
import 'package:anchor/features/notes/data/repository/note_attachments_repository.dart';
import 'package:anchor/features/notes/data/repository/note_revisions_store.dart';
import 'package:anchor/features/notes/data/repository/notes_repository.dart';
import 'package:anchor/features/notes/domain/note_attachment.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;

typedef _Answer = ({int status, Map<String, Object?> body});

/// Answers attachment copies with [copyAnswer], or makes the copy.
class _FakeServer implements HttpClientAdapter {
  final copies = <Map<String, Object?>>[];
  final uploads = <String>[];
  _Answer? copyAnswer;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    final copy = RegExp(
      r'^/api/notes/([^/]+)/attachments/copy$',
    ).firstMatch(options.path);
    final upload = RegExp(
      r'^/api/notes/([^/]+)/attachments$',
    ).firstMatch(options.path);
    if (options.method == 'POST' && upload != null) {
      final filename = (options.data as FormData).files.single.value.filename!;
      uploads.add(filename);
      return ResponseBody.fromString(
        jsonEncode({
          'id': 'uploaded-${uploads.length}',
          'noteId': upload.group(1),
          'type': 'image',
          'originalFilename': filename,
          'mimeType': 'image/jpeg',
          'fileSize': 3,
        }),
        201,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (options.method != 'POST' || copy == null) {
      return ResponseBody.fromString('', 404);
    }
    final request = Map<String, Object?>.from(options.data as Map);
    copies.add(request);
    final answer =
        copyAnswer ??
        (
          status: 201,
          body: {
            'id': request['id'],
            'noteId': copy.group(1),
            'type': 'image',
            'originalFilename': 'beach.jpg',
            'mimeType': 'image/jpeg',
            'fileSize': 3,
            'position': 0,
            'uploadedByUserId': 'user-1',
          },
        );
    return ResponseBody.fromString(
      jsonEncode(answer.body),
      answer.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const author = User(id: 'user-1', email: 'me@example.com', name: 'Me');

  late Directory files;
  late Directory documents;
  late Directory cache;
  late AppDatabase db;
  late _FakeServer server;
  late NoteAttachmentsRepository attachments;
  late NotesRepository notes;

  setUp(() async {
    files = Directory.systemTemp.createTempSync('anchor-copy');
    documents = Directory(path.join(files.path, 'documents'))..createSync();
    cache = Directory(path.join(files.path, 'cache'))..createSync();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => call.method == 'getApplicationCacheDirectory'
              ? cache.path
              : documents.path,
        );
    db = AppDatabase.forTesting(NativeDatabase.memory());
    server = _FakeServer();
    attachments = NoteAttachmentsRepository(
      db,
      Dio()..httpClientAdapter = server,
    );
    notes = NotesRepository(
      db,
      attachments,
      NoteRevisionsStore(db, () async => author),
    );
  });

  tearDown(() async {
    await db.close();
    files.deleteSync(recursive: true);
  });

  File fileIn(Directory root, String name) {
    final file = File(path.join(root.path, 'attachments', 'n1', name));
    file.parent.createSync(recursive: true);
    return file..writeAsBytesSync([1, 2, 3]);
  }

  Future<void> insertAttachment(
    String id, {
    required AttachmentSyncStatus status,
    int position = 0,
    String noteId = 'n1',
    String? serverId,
    File? file,
    String filename = 'beach.jpg',
  }) {
    return db
        .into(db.noteAttachments)
        .insert(
          NoteAttachmentsCompanion.insert(
            id: id,
            noteId: noteId,
            type: 'image',
            originalFilename: filename,
            mimeType: 'image/jpeg',
            fileSize: 3,
            position: Value(position),
            localPath: Value(file?.path),
            syncStatus: Value(status.dbValue),
            serverAttachmentId: Value(serverId),
          ),
        );
  }

  Future<List<AttachmentRow>> rowsOf(String noteId) =>
      (db.select(db.noteAttachments)
            ..where((tbl) => tbl.noteId.equals(noteId))
            ..orderBy([(tbl) => OrderingTerm(expression: tbl.position)]))
          .get();

  Future<void> insertSource({String permission = 'owner'}) async {
    await db
        .into(db.notes)
        .insert(
          NotesCompanion.insert(
            id: 'n1',
            title: 'Packing list',
            content: const Value('[{"insert":"Sunscreen\\n"}]'),
            background: const Value('color_teal'),
            isPinned: const Value(true),
            isArchived: const Value(true),
            permission: Value(permission),
            isSynced: const Value(true),
            reminderAt: const Value('2026-12-20T09:00:00.000Z'),
          ),
        );
    for (final tag in ['t1', 't2']) {
      await db
          .into(db.tags)
          .insert(TagsCompanion.insert(id: tag, name: 'Tag $tag'));
      await db
          .into(db.noteTags)
          .insert(
            NoteTagsCompanion(noteId: const Value('n1'), tagId: Value(tag)),
          );
    }
  }

  group('making a copy', () {
    test('copies the text, background and tags, and nothing else', () async {
      await insertSource();

      final copy = (await notes.copyNote('n1'))!;

      expect(copy.id, isNot('n1'));
      expect(copy.title, 'Packing list');
      expect(copy.content, '[{"insert":"Sunscreen\\n"}]');
      expect(copy.background, 'color_teal');
      expect(copy.tagIds, unorderedEquals(['t1', 't2']));
      expect(copy.isPinned, isFalse);
      expect(copy.isArchived, isFalse);
      expect(copy.reminder, isNull);
      expect(copy.isOwner, isTrue);
      expect(copy.isSynced, isFalse);
    });

    test('a view-only note becomes a note of your own', () async {
      await insertSource(permission: 'viewer');

      final copy = (await notes.copyNote('n1'))!;

      expect(copy.isOwner, isTrue);
      expect(copy.canEdit, isTrue);
    });

    test(
      'copies the attachments in order, each with a file of its own',
      () async {
        await insertSource();
        final cached = fileIn(cache, 'sa-beach.jpg');
        final waiting = fileIn(documents, 'up-beach.jpg');
        await insertAttachment(
          'sa',
          status: AttachmentSyncStatus.synced,
          serverId: 'sa',
          file: cached,
        );
        await insertAttachment(
          'sb',
          status: AttachmentSyncStatus.synced,
          serverId: 'sb',
          position: 1,
        );
        await insertAttachment(
          'up',
          status: AttachmentSyncStatus.pendingUpload,
          position: 2,
          file: waiting,
        );
        await insertAttachment(
          'gone',
          status: AttachmentSyncStatus.pendingDelete,
          serverId: 'gone',
          position: 3,
        );
        await insertAttachment(
          'lost',
          status: AttachmentSyncStatus.pendingUpload,
          position: 4,
        );

        final copy = (await notes.copyNote('n1'))!;
        final rows = await rowsOf(copy.id);

        expect(rows.map((row) => row.position), [0, 1, 2]);
        expect(rows.map((row) => row.syncStatus), [
          'pending_copy',
          'pending_copy',
          'pending_upload',
        ]);
        expect(rows.map((row) => row.copiedFromId), ['sa', 'sb', null]);
        expect(rows.map((row) => row.copiedFromNoteId), ['n1', 'n1', null]);

        expect(path.isWithin(cache.path, rows[0].localPath!), isTrue);
        expect(rows[1].localPath, isNull);
        expect(path.isWithin(documents.path, rows[2].localPath!), isTrue);
        for (final row in [rows[0], rows[2]]) {
          expect(File(row.localPath!).readAsBytesSync(), [1, 2, 3]);
        }
        expect(cached.existsSync(), isTrue);
        expect(waiting.existsSync(), isTrue);
        expect(await rowsOf('n1'), hasLength(5));
      },
    );

    test('a copy of a copy not yet made copies the same original', () async {
      await insertSource();
      await insertAttachment(
        'sa',
        status: AttachmentSyncStatus.synced,
        serverId: 'sa',
      );

      final first = (await notes.copyNote('n1'))!;
      final second = (await notes.copyNote(first.id))!;
      final row = (await rowsOf(second.id)).single;

      expect(row.syncStatus, 'pending_copy');
      expect(row.copiedFromId, 'sa');
      expect(row.copiedFromNoteId, 'n1');
    });

    test('a copy not yet made shows the original file', () async {
      await insertSource();
      await insertAttachment(
        'sa',
        status: AttachmentSyncStatus.synced,
        serverId: 'sa',
      );

      final copy = (await notes.copyNote('n1'))!;
      final attachment =
          (await attachments.watchAttachments(copy.id).first).single;

      final key = attachmentFileKeyOf(attachment);
      expect(key.noteId, 'n1');
      expect(key.attachmentId, 'sa');
    });
  });

  group('sending copies', () {
    late String copyId;
    late String copiedRowId;
    late String uncachedRowId;

    setUp(() async {
      await insertSource();
      await insertAttachment(
        'sa',
        status: AttachmentSyncStatus.synced,
        serverId: 'sa',
        file: fileIn(cache, 'sa-beach.jpg'),
      );
      await insertAttachment(
        'sb',
        status: AttachmentSyncStatus.synced,
        serverId: 'sb',
        position: 1,
      );
      copyId = (await notes.copyNote('n1'))!.id;
      final rows = await rowsOf(copyId);
      copiedRowId = rows[0].id;
      uncachedRowId = rows[1].id;
    });

    test('the server makes each copy under the id the phone gave it', () async {
      await attachments.sync();

      expect(server.copies, [
        {'attachmentId': 'sa', 'id': copiedRowId},
        {'attachmentId': 'sb', 'id': uncachedRowId},
      ]);
      final rows = await rowsOf(copyId);
      expect(rows.map((row) => row.syncStatus), ['synced', 'synced']);
      expect(rows.map((row) => row.serverAttachmentId), [
        copiedRowId,
        uncachedRowId,
      ]);
      expect(rows.map((row) => row.copiedFromId), [null, null]);
      expect(rows.map((row) => row.position), [0, 1]);
      expect(File(rows[0].localPath!).existsSync(), isTrue);
    });

    test('a copy the feed brings first counts as made', () async {
      await attachments.applyServerAttachments(copyId, [
        NoteAttachment(
          id: copiedRowId,
          noteId: copyId,
          type: AttachmentType.image,
          originalFilename: 'beach.jpg',
          mimeType: 'image/jpeg',
          fileSize: 3,
        ),
      ]);

      final row = (await rowsOf(
        copyId,
      )).firstWhere((row) => row.id == copiedRowId);
      expect(row.syncStatus, 'synced');
      expect(row.copiedFromId, isNull);
      expect(row.copiedFromNoteId, isNull);
    });

    test('when the original is gone, the phone sends its own file, and a copy '
        'with no file is dropped', () async {
      server.copyAnswer = (
        status: 404,
        body: {'statusCode': 404, 'code': 'ATTACHMENT_NOT_FOUND'},
      );

      await attachments.sync();

      final row = (await rowsOf(copyId)).single;
      expect(row.id, copiedRowId);
      expect(row.syncStatus, 'pending_upload');
      expect(row.copiedFromId, isNull);
      expect(path.isWithin(documents.path, row.localPath!), isTrue);
      expect(File(row.localPath!).existsSync(), isTrue);
    });

    test('a server from before copies gets the phone\'s own file, and a copy '
        'with no file waits', () async {
      server.copyAnswer = (
        status: 404,
        body: {
          'statusCode': 404,
          'message': 'Cannot POST /api/notes/x/attachments/copy',
        },
      );

      await attachments.sync();

      final rows = await rowsOf(copyId);
      expect(rows.map((row) => row.syncStatus), [
        'pending_upload',
        'pending_copy',
      ]);
      expect(rows[1].copiedFromId, 'sb');
    });

    test('a refused copy waits for Retry, which sends it again', () async {
      server.copyAnswer = (
        status: 403,
        body: {'statusCode': 403, 'code': 'FORBIDDEN'},
      );

      await attachments.sync();
      expect((await rowsOf(copyId)).map((row) => row.syncStatus), [
        'upload_failed',
        'upload_failed',
      ]);

      await attachments.retryUpload(copiedRowId);
      final row = (await rowsOf(
        copyId,
      )).firstWhere((row) => row.id == copiedRowId);
      expect(row.syncStatus, 'pending_copy');
      expect(row.copiedFromId, 'sa');
    });

    test('deleting a copy not yet made removes it and its file', () async {
      final file = (await rowsOf(copyId))[0].localPath!;

      await attachments.deleteAttachment(copyId, copiedRowId);

      expect((await rowsOf(copyId)).map((row) => row.id), [uncachedRowId]);
      expect(File(file).existsSync(), isFalse);
      await attachments.sync();
      expect(server.copies.map((copy) => copy['id']), [uncachedRowId]);
    });
  });

  test(
    'an older server gets the phone\'s own files in the note\'s order',
    () async {
      await insertSource();
      for (final (index, name) in [
        'first.jpg',
        'second.jpg',
        'third.jpg',
      ].indexed) {
        await insertAttachment(
          'server-$index',
          status: AttachmentSyncStatus.synced,
          serverId: 'server-$index',
          position: index,
          filename: name,
          file: fileIn(cache, name),
        );
      }
      final copyId = (await notes.copyNote('n1'))!.id;
      server.copyAnswer = (
        status: 404,
        body: {'statusCode': 404, 'message': 'Cannot POST'},
      );

      await attachments.sync();
      await attachments.sync();

      expect(server.uploads, ['third.jpg', 'second.jpg', 'first.jpg']);
      expect((await rowsOf(copyId)).map((row) => row.syncStatus).toSet(), {
        'synced',
      });
    },
  );
}
