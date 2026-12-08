import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'local_message_database.g.dart';

const int kLocalSeqId = 0xFFFFFFF;

class DialogRows extends Table {
  TextColumn get topicId => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  DateTimeColumn get touched => dateTime().nullable()();
  IntColumn get lastSeq => integer().nullable()();
  TextColumn get lastPreview => text().withDefault(const Constant(''))();
  BoolColumn get lastFromMine => boolean().withDefault(const Constant(false))();
  IntColumn get unread => integer().withDefault(const Constant(0))();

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

  @override
  Set<Column<Object>> get primaryKey => {clientId};
}

@DriftDatabase(tables: [DialogRows, MessageRows, OutboxRows])
class LocalMessageDatabase extends _$LocalMessageDatabase {
  LocalMessageDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'voosu_messages',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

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

  Future<void> reconcileOwnServerMessage({
    required String topicId,
    required int serverSeq,
    required String text,
    required String fromUserId,
    DateTime? sentAt,
  }) async {
    final pending = await pendingOutbox(topicId: topicId);
    OutboxRow? match;
    for (final item in pending) {
      if (_textFromOutboxPayload(item.payloadJson) == text) {
        match = item;
        break;
      }
    }
    if (match != null) {
      await promoteQueuedToSent(
        clientId: match.clientId,
        topicId: topicId,
        serverSeq: serverSeq,
        sentAt: sentAt,
      );
      return;
    }
    await upsertServerMessage(
      clientId: '$topicId:$serverSeq',
      topicId: topicId,
      seq: serverSeq,
      text: text,
      fromUserId: fromUserId,
      isMine: true,
      sentAt: sentAt,
    );
  }

  static String _textFromOutboxPayload(String payloadJson) {
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is Map && decoded['text'] != null) {
        return decoded['text'].toString();
      }
    } catch (_) {}
    return '';
  }

  Future<void> upsertDialog({
    required String topicId,
    required String title,
    DateTime? touched,
    int? lastSeq,
    String? lastPreview,
    bool? lastFromMine,
    int? unread,
  }) async {
    final existing = await (select(
      dialogRows,
    )..where((d) => d.topicId.equals(topicId))).getSingleOrNull();

    if (existing == null) {
      await into(dialogRows).insert(
        DialogRowsCompanion.insert(
          topicId: topicId,
          title: Value(title),
          touched: Value(touched),
          lastSeq: Value(lastSeq),
          lastPreview: Value(lastPreview ?? ''),
          lastFromMine: Value(lastFromMine ?? false),
          unread: Value(unread ?? 0),
        ),
      );
      return;
    }

    await (update(dialogRows)..where((d) => d.topicId.equals(topicId))).write(
      DialogRowsCompanion(
        title: title.isNotEmpty ? Value(title) : const Value.absent(),
        touched: touched != null ? Value(touched) : const Value.absent(),
        lastSeq: lastSeq != null ? Value(lastSeq) : const Value.absent(),
        lastPreview: lastPreview != null
            ? Value(lastPreview)
            : const Value.absent(),
        lastFromMine: lastFromMine != null
            ? Value(lastFromMine)
            : const Value.absent(),
        unread: unread != null ? Value(unread) : const Value.absent(),
      ),
    );
  }

  Future<void> upsertServerMessage({
    required String clientId,
    required String topicId,
    required int seq,
    required String text,
    required String fromUserId,
    required bool isMine,
    DateTime? sentAt,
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
        ),
      );
      await into(outboxRows).insert(
        OutboxRowsCompanion.insert(
          clientId: clientId,
          topicId: topicId,
          payloadJson: payloadJson,
          createdAt: sentAt,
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

  Future<MessageRow?> latestMessage(String topicId) async {
    final rows = await messagesForTopic(topicId);
    if (rows.isEmpty) return null;
    rows.sort((a, b) {
      final bySeq = a.seq.compareTo(b.seq);
      if (bySeq != 0) return bySeq;
      final at = a.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return at.compareTo(bt);
    });
    return rows.last;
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
    await (delete(messageRows)..where(
          (m) => m.topicId.equals(topicId) & m.seq.isIn(list),
        ))
        .go();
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
      final dialog = await dialogById(fromId);
      if (dialog != null) {
        await (delete(dialogRows)..where((d) => d.topicId.equals(fromId))).go();
        await upsertDialog(
          topicId: toId,
          title: dialog.title,
          touched: dialog.touched,
          lastSeq: dialog.lastSeq,
          lastPreview: dialog.lastPreview,
          lastFromMine: dialog.lastFromMine,
          unread: dialog.unread,
        );
      }
      final messages = await messagesForTopic(fromId);
      for (final m in messages) {
        await (delete(
          messageRows,
        )..where((r) => r.clientId.equals(m.clientId))).go();
        await into(messageRows).insertOnConflictUpdate(
          MessageRowsCompanion.insert(
            clientId: m.clientId.replaceFirst(fromId, toId),
            topicId: toId,
            seq: m.seq,
            body: m.body,
            fromUserId: m.fromUserId,
            isMine: m.isMine,
            sentAt: Value(m.sentAt),
            status: m.status,
          ),
        );
      }
      final outbox = await pendingOutbox(topicId: fromId);
      for (final o in outbox) {
        await (delete(
          outboxRows,
        )..where((r) => r.clientId.equals(o.clientId))).go();
        await into(outboxRows).insert(
          OutboxRowsCompanion.insert(
            clientId: o.clientId,
            topicId: toId,
            payloadJson: o.payloadJson,
            createdAt: o.createdAt,
            attempts: Value(o.attempts),
          ),
        );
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
