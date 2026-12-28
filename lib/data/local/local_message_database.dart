import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:voosu/core/local/local_data_path.dart';

part 'local_message_database.g.dart';

const int kLocalSeqId = 0xFFFFFFF;

class DialogRows extends Table {
  TextColumn get topicId => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get username => text().withDefault(const Constant(''))();
  TextColumn get photoFileId => text().withDefault(const Constant(''))();
  DateTimeColumn get touched => dateTime().nullable()();
  IntColumn get lastSeq => integer().nullable()();
  TextColumn get lastPreview => text().withDefault(const Constant(''))();
  BoolColumn get lastFromMine => boolean().withDefault(const Constant(false))();
  IntColumn get unread => integer().withDefault(const Constant(0))();
  BoolColumn get muted => boolean().withDefault(const Constant(false))();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get lastSeenAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {topicId};
}

class MessageRows extends Table {
  TextColumn get clientId => text()();
  TextColumn get topicId => text()();
  IntColumn get seq => integer()();
  TextColumn get body => text()();
  TextColumn get fromUserId => text()();
  BoolColumn get isMine => boolean()();
  DateTimeColumn get sentAt => dateTime().nullable()();
  TextColumn get status => text()();
  TextColumn get headJson => text().withDefault(const Constant(''))();
  TextColumn get contentJson => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {clientId};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {topicId, seq},
  ];
}

class OutboxRows extends Table {
  TextColumn get clientId => text()();
  TextColumn get topicId => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get headJson => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {clientId};
}

@DriftDatabase(tables: [DialogRows, MessageRows, OutboxRows])
class LocalMessageDatabase extends _$LocalMessageDatabase {
  LocalMessageDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'voosu_messages',
      native: DriftNativeOptions(databaseDirectory: localDatabaseDirectory),
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );
  }

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(dialogRows, dialogRows.username);
      }
      if (from < 3) {
        await m.addColumn(dialogRows, dialogRows.photoFileId);
      }
      if (from < 4) {
        await _collapseDuplicateMessages();
      }
      if (from < 5) {
        await m.addColumn(dialogRows, dialogRows.muted);
        await m.addColumn(dialogRows, dialogRows.pinned);
        await m.addColumn(dialogRows, dialogRows.archived);
        await m.addColumn(dialogRows, dialogRows.lastSeenAt);
        await m.addColumn(messageRows, messageRows.headJson);
        await m.addColumn(messageRows, messageRows.contentJson);
        await m.addColumn(outboxRows, outboxRows.headJson);
      }
    },
  );

  Future<void> _collapseDuplicateMessages() async {
    final rows = await select(messageRows).get();
    final byKey = <String, List<MessageRow>>{};
    for (final r in rows) {
      byKey.putIfAbsent('${r.topicId}\u0000${r.seq}', () => []).add(r);
    }
    for (final group in byKey.values) {
      if (group.length < 2) continue;
      group.sort((a, b) {
        final aSynth = a.clientId.contains(':');
        final bSynth = b.clientId.contains(':');
        if (aSynth != bSynth) return aSynth ? 1 : -1;
        final aSent = a.status == 'sent' ? 0 : 1;
        final bSent = b.status == 'sent' ? 0 : 1;
        return aSent.compareTo(bSent);
      });
      for (final drop in group.skip(1)) {
        await (delete(
          messageRows,
        )..where((m) => m.clientId.equals(drop.clientId))).go();
        await (delete(
          outboxRows,
        )..where((o) => o.clientId.equals(drop.clientId))).go();
      }
    }
  }

  Future<void> clearAll() async {
    await transaction(() async {
      await delete(outboxRows).go();
      await delete(messageRows).go();
      await delete(dialogRows).go();
    });
  }

  Stream<List<DialogRow>> watchDialogs() {
    return (select(
      dialogRows,
    )..orderBy([(d) => OrderingTerm.desc(d.touched)])).watch();
  }

  Future<List<DialogRow>> allDialogs() {
    return (select(
      dialogRows,
    )..orderBy([(d) => OrderingTerm.desc(d.touched)])).get();
  }

  Stream<List<MessageRow>> watchMessages(String topicId) {
    return (select(messageRows)
          ..where((m) => m.topicId.equals(topicId))
          ..orderBy([(m) => OrderingTerm.asc(m.seq)]))
        .watch();
  }

  Future<List<MessageRow>> messagesForTopic(String topicId) {
    return (select(messageRows)
          ..where((m) => m.topicId.equals(topicId))
          ..orderBy([(m) => OrderingTerm.asc(m.seq)]))
        .get();
  }

  Future<MessageRow?> messageByTopicSeq(String topicId, int seq) {
    return (select(messageRows)
          ..where((m) => m.topicId.equals(topicId) & m.seq.equals(seq)))
        .getSingleOrNull();
  }

  Future<int> maxServerSeq(String topicId) async {
    final row =
        await (select(messageRows)
              ..where(
                (m) =>
                    m.topicId.equals(topicId) &
                    m.seq.isSmallerThanValue(kLocalSeqId),
              )
              ..orderBy([(m) => OrderingTerm.desc(m.seq)])
              ..limit(1))
            .getSingleOrNull();
    return row?.seq ?? 0;
  }

  Future<int> nextLocalSeq(String topicId) async {
    final row =
        await (select(messageRows)
              ..where(
                (m) =>
                    m.topicId.equals(topicId) &
                    m.seq.isBiggerOrEqualValue(kLocalSeqId),
              )
              ..orderBy([(m) => OrderingTerm.desc(m.seq)])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) {
      return kLocalSeqId;
    }

    return row.seq + 1;
  }

  Future<List<OutboxRow>> pendingOutbox({String? topicId}) {
    final query = select(outboxRows)
      ..orderBy([(o) => OrderingTerm.asc(o.createdAt)]);
    if (topicId != null) {
      query.where((o) => o.topicId.equals(topicId));
    }
    return query.get();
  }

  Future<void> applyServerMessage({
    required String topicId,
    required int serverSeq,
    required String text,
    required String fromUserId,
    required bool isMine,
    DateTime? sentAt,
    String headJson = '',
    String contentJson = '',
  }) async {
    if (serverSeq <= 0 || serverSeq >= kLocalSeqId) {
      return;
    }

    final bySeq =
        await (select(messageRows)..where(
              (m) => m.topicId.equals(topicId) & m.seq.equals(serverSeq),
            ))
            .getSingleOrNull();
    if (bySeq != null) {
      if (bySeq.status != 'sent' ||
          bySeq.body != text ||
          bySeq.headJson != headJson ||
          bySeq.contentJson != contentJson) {
        await (update(
          messageRows,
        )..where((m) => m.clientId.equals(bySeq.clientId))).write(
          MessageRowsCompanion(
            body: Value(text),
            fromUserId: Value(fromUserId),
            isMine: Value(isMine),
            sentAt: Value(sentAt),
            status: const Value('sent'),
            headJson: Value(headJson),
            contentJson: Value(contentJson),
          ),
        );
      }
      return;
    }

    if (isMine) {
      final pending = await pendingOutbox(topicId: topicId);
      if (pending.isNotEmpty) {
        await promoteQueuedToSent(
          clientId: pending.first.clientId,
          topicId: topicId,
          serverSeq: serverSeq,
          sentAt: sentAt,
        );
        return;
      }
    }

    await upsertServerMessage(
      clientId: '$topicId:$serverSeq',
      topicId: topicId,
      seq: serverSeq,
      text: text,
      fromUserId: fromUserId,
      isMine: isMine,
      sentAt: sentAt,
      headJson: headJson,
      contentJson: contentJson,
    );
  }

  Future<void> upsertDialog({
    required String topicId,
    required String title,
    String? username,
    String? photoFileId,
    bool clearPhotoFileId = false,
    DateTime? touched,
    int? lastSeq,
    String? lastPreview,
    bool? lastFromMine,
    int? unread,
    bool? muted,
    bool? pinned,
    bool? archived,
    DateTime? lastSeenAt,
  }) async {
    await into(dialogRows).insert(
      DialogRowsCompanion.insert(
        topicId: topicId,
        title: Value(title),
        username: Value(username ?? ''),
        photoFileId: Value(photoFileId ?? ''),
        touched: Value(touched),
        lastSeq: Value(lastSeq),
        lastPreview: Value(lastPreview ?? ''),
        lastFromMine: Value(lastFromMine ?? false),
        unread: Value(unread ?? 0),
        muted: Value(muted ?? false),
        pinned: Value(pinned ?? false),
        archived: Value(archived ?? false),
        lastSeenAt: Value(lastSeenAt),
      ),
      onConflict: DoUpdate(
        (_) => DialogRowsCompanion(
          title: title.isNotEmpty ? Value(title) : const Value.absent(),
          username: username != null ? Value(username) : const Value.absent(),
          photoFileId: clearPhotoFileId
              ? const Value('')
              : (photoFileId != null
                    ? Value(photoFileId)
                    : const Value.absent()),
          touched: touched != null ? Value(touched) : const Value.absent(),
          lastSeq: lastSeq != null ? Value(lastSeq) : const Value.absent(),
          lastPreview: lastPreview != null
              ? Value(lastPreview)
              : const Value.absent(),
          lastFromMine: lastFromMine != null
              ? Value(lastFromMine)
              : const Value.absent(),
          unread: unread != null ? Value(unread) : const Value.absent(),
          muted: muted != null ? Value(muted) : const Value.absent(),
          pinned: pinned != null ? Value(pinned) : const Value.absent(),
          archived: archived != null ? Value(archived) : const Value.absent(),
          lastSeenAt: lastSeenAt != null
              ? Value(lastSeenAt)
              : const Value.absent(),
        ),
      ),
    );
  }

  Future<void> updateDialogPrefs(
    String topicId, {
    bool? muted,
    bool? pinned,
    bool? archived,
  }) {
    return (update(dialogRows)..where((d) => d.topicId.equals(topicId))).write(
      DialogRowsCompanion(
        muted: muted != null ? Value(muted) : const Value.absent(),
        pinned: pinned != null ? Value(pinned) : const Value.absent(),
        archived: archived != null ? Value(archived) : const Value.absent(),
      ),
    );
  }

  Future<void> updateDialogLastSeen(String topicId, DateTime at) {
    return (update(dialogRows)..where((d) => d.topicId.equals(topicId))).write(
      DialogRowsCompanion(lastSeenAt: Value(at)),
    );
  }

  Stream<DialogRow?> watchDialog(String topicId) {
    return (select(
      dialogRows,
    )..where((d) => d.topicId.equals(topicId))).watchSingleOrNull();
  }

  Future<List<MessageRow>> mediaMessages(String topicId) {
    return (select(messageRows)
          ..where(
            (m) => m.topicId.equals(topicId) & m.contentJson.equals('').not(),
          )
          ..orderBy([(m) => OrderingTerm.desc(m.seq)]))
        .get();
  }

  Stream<List<MessageRow>> watchMediaMessages(String topicId) {
    return (select(messageRows)
          ..where(
            (m) => m.topicId.equals(topicId) & m.contentJson.equals('').not(),
          )
          ..orderBy([(m) => OrderingTerm.desc(m.seq)]))
        .watch();
  }

  Future<List<MessageRow>> searchMessages(
    String query, {
    int limit = 40,
    String? topicId,
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return Future.value(const []);
    }
    return (select(messageRows)
          ..where(
            (m) =>
                m.body.lower().like('%$q%') &
                (topicId == null
                    ? const Constant(true)
                    : m.topicId.equals(topicId)),
          )
          ..orderBy([(m) => OrderingTerm.desc(m.sentAt)])
          ..limit(limit))
        .get();
  }

  Future<void> upsertServerMessage({
    required String clientId,
    required String topicId,
    required int seq,
    required String text,
    required String fromUserId,
    required bool isMine,
    DateTime? sentAt,
    String headJson = '',
    String contentJson = '',
  }) async {
    final bySeq =
        await (select(messageRows)
              ..where((m) => m.topicId.equals(topicId) & m.seq.equals(seq)))
            .getSingleOrNull();
    if (bySeq != null) {
      await (update(
        messageRows,
      )..where((m) => m.clientId.equals(bySeq.clientId))).write(
        MessageRowsCompanion(
          body: Value(text),
          fromUserId: Value(fromUserId),
          isMine: Value(isMine),
          sentAt: Value(sentAt),
          status: const Value('sent'),
          headJson: Value(headJson),
          contentJson: Value(contentJson),
        ),
      );
      return;
    }

    await into(messageRows).insertOnConflictUpdate(
      MessageRowsCompanion.insert(
        clientId: clientId,
        topicId: topicId,
        seq: seq,
        body: text,
        fromUserId: fromUserId,
        isMine: isMine,
        sentAt: Value(sentAt),
        status: 'sent',
        headJson: Value(headJson),
        contentJson: Value(contentJson),
      ),
    );
  }

  Future<void> insertQueuedMessage({
    required String clientId,
    required String topicId,
    required int seq,
    required String text,
    required String fromUserId,
    required DateTime sentAt,
    required String payloadJson,
    String headJson = '',
    String contentJson = '',
  }) async {
    await transaction(() async {
      await into(messageRows).insert(
        MessageRowsCompanion.insert(
          clientId: clientId,
          topicId: topicId,
          seq: seq,
          body: text,
          fromUserId: fromUserId,
          isMine: true,
          sentAt: Value(sentAt),
          status: 'queued',
          headJson: Value(headJson),
          contentJson: Value(contentJson),
        ),
      );
      await into(outboxRows).insert(
        OutboxRowsCompanion.insert(
          clientId: clientId,
          topicId: topicId,
          payloadJson: payloadJson,
          createdAt: sentAt,
          headJson: Value(headJson),
        ),
      );
    });
  }

  Future<void> markMessageStatus(String clientId, String status) {
    return (update(messageRows)..where((m) => m.clientId.equals(clientId)))
        .write(MessageRowsCompanion(status: Value(status)));
  }

  Future<void> promoteQueuedToSent({
    required String clientId,
    required String topicId,
    required int serverSeq,
    DateTime? sentAt,
  }) async {
    await transaction(() async {
      final existing = await (select(
        messageRows,
      )..where((m) => m.clientId.equals(clientId))).getSingleOrNull();
      if (existing == null) {
        await (delete(
          outboxRows,
        )..where((o) => o.clientId.equals(clientId))).go();
        return;
      }
      if (existing.seq == serverSeq && existing.status == 'sent') {
        await (delete(
          outboxRows,
        )..where((o) => o.clientId.equals(clientId))).go();
        return;
      }

      await (delete(messageRows)..where(
            (m) =>
                m.topicId.equals(topicId) &
                m.seq.equals(serverSeq) &
                m.clientId.isNotValue(clientId),
          ))
          .go();
      await (update(
        messageRows,
      )..where((m) => m.clientId.equals(clientId))).write(
        MessageRowsCompanion(
          topicId: Value(topicId),
          seq: Value(serverSeq),
          status: const Value('sent'),
          sentAt: sentAt != null ? Value(sentAt) : const Value.absent(),
        ),
      );
      await (delete(
        outboxRows,
      )..where((o) => o.clientId.equals(clientId))).go();
    });
  }

  Future<void> bumpOutboxAttempt(String clientId) async {
    final row = await (select(
      outboxRows,
    )..where((o) => o.clientId.equals(clientId))).getSingleOrNull();
    if (row == null) return;
    await (update(outboxRows)..where((o) => o.clientId.equals(clientId))).write(
      OutboxRowsCompanion(attempts: Value(row.attempts + 1)),
    );
  }

  Future<int?> outboxAttempts(String clientId) async {
    final row = await (select(
      outboxRows,
    )..where((o) => o.clientId.equals(clientId))).getSingleOrNull();
    return row?.attempts;
  }

  Future<DialogRow?> dialogById(String topicId) {
    return (select(
      dialogRows,
    )..where((d) => d.topicId.equals(topicId))).getSingleOrNull();
  }

  Future<MessageRow?> latestMessage(String topicId) {
    return (select(messageRows)
          ..where((m) => m.topicId.equals(topicId))
          ..orderBy([
            (m) => OrderingTerm.desc(m.seq),
            (m) => OrderingTerm.desc(m.sentAt),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> markDialogRead(String topicId) {
    return upsertDialog(topicId: topicId, title: '', unread: 0);
  }

  Future<void> deleteDialogAndMessages(String topicId) async {
    await transaction(() async {
      await (delete(dialogRows)..where((d) => d.topicId.equals(topicId))).go();
      await (delete(messageRows)..where((m) => m.topicId.equals(topicId))).go();
      await (delete(outboxRows)..where((o) => o.topicId.equals(topicId))).go();
    });
  }

  Future<void> deleteMessagesBySeq(String topicId, Iterable<int> seqs) async {
    final list = seqs.toList();
    if (list.isEmpty) return;
    await (delete(
      messageRows,
    )..where((m) => m.topicId.equals(topicId) & m.seq.isIn(list))).go();
    await refreshDialogPreviewFromLatest(topicId);
  }

  Future<void> refreshDialogPreviewFromLatest(String topicId) async {
    final latest = await latestMessage(topicId);
    if (latest == null) {
      await upsertDialog(
        topicId: topicId,
        title: '',
        lastSeq: 0,
        lastPreview: '',
        lastFromMine: false,
      );
      return;
    }
    await updateDialogPreview(
      topicId: topicId,
      preview: latest.body,
      isMine: latest.isMine,
      seq: latest.seq,
      touched: latest.sentAt,
    );
  }

  Future<void> remapTopicId(String fromId, String toId) async {
    if (fromId == toId) return;
    await transaction(() async {
      final fromDialog = await dialogById(fromId);
      if (fromDialog != null) {
        final toDialog = await dialogById(toId);
        await (delete(dialogRows)..where((d) => d.topicId.equals(fromId))).go();
        if (toDialog == null) {
          await upsertDialog(
            topicId: toId,
            title: fromDialog.title,
            username: fromDialog.username,
            photoFileId: fromDialog.photoFileId,
            touched: fromDialog.touched,
            lastSeq: fromDialog.lastSeq,
            lastPreview: fromDialog.lastPreview,
            lastFromMine: fromDialog.lastFromMine,
            unread: fromDialog.unread,
            muted: fromDialog.muted,
            pinned: fromDialog.pinned,
            archived: fromDialog.archived,
            lastSeenAt: fromDialog.lastSeenAt,
          );
        } else {
          final fromTouched = fromDialog.touched;
          final toTouched = toDialog.touched;
          final preferFrom =
              fromTouched != null &&
              (toTouched == null || fromTouched.isAfter(toTouched));
          await upsertDialog(
            topicId: toId,
            title: toDialog.title.isNotEmpty
                ? toDialog.title
                : fromDialog.title,
            username: toDialog.username.isNotEmpty
                ? toDialog.username
                : fromDialog.username,
            photoFileId: toDialog.photoFileId.isNotEmpty
                ? toDialog.photoFileId
                : fromDialog.photoFileId,
            touched: preferFrom ? fromTouched : toTouched,
            lastSeq: preferFrom
                ? (fromDialog.lastSeq ?? toDialog.lastSeq)
                : (toDialog.lastSeq ?? fromDialog.lastSeq),
            lastPreview: preferFrom
                ? (fromDialog.lastPreview.isNotEmpty
                      ? fromDialog.lastPreview
                      : toDialog.lastPreview)
                : (toDialog.lastPreview.isNotEmpty
                      ? toDialog.lastPreview
                      : fromDialog.lastPreview),
            lastFromMine: preferFrom
                ? fromDialog.lastFromMine
                : toDialog.lastFromMine,
            unread: fromDialog.unread > toDialog.unread
                ? fromDialog.unread
                : toDialog.unread,
          );
        }
      }

      final messages = await messagesForTopic(fromId);
      for (final m in messages) {
        final existingOnTarget =
            await (select(messageRows)
                  ..where((r) => r.topicId.equals(toId) & r.seq.equals(m.seq)))
                .getSingleOrNull();
        if (existingOnTarget != null) {
          await (delete(
            messageRows,
          )..where((r) => r.clientId.equals(m.clientId))).go();
          continue;
        }
        await (update(messageRows)..where((r) => r.clientId.equals(m.clientId)))
            .write(MessageRowsCompanion(topicId: Value(toId)));
      }

      final outbox = await pendingOutbox(topicId: fromId);
      for (final o in outbox) {
        await (update(outboxRows)..where((r) => r.clientId.equals(o.clientId)))
            .write(OutboxRowsCompanion(topicId: Value(toId)));
      }
    });
  }

  Future<void> updateDialogPreview({
    required String topicId,
    required String preview,
    required bool isMine,
    required int seq,
    DateTime? touched,
    String? title,
  }) {
    final serverSeq = seq > 0 && seq < kLocalSeqId ? seq : null;
    return upsertDialog(
      topicId: topicId,
      title: title ?? '',
      touched: touched ?? DateTime.now(),
      lastSeq: serverSeq,
      lastPreview: _clipPreview(preview),
      lastFromMine: isMine,
    );
  }

  static String _clipPreview(String text, {int max = 100}) {
    final trimmed = text.trim();
    if (trimmed.length <= max) return trimmed;
    return '${trimmed.substring(0, max)}...';
  }
}
