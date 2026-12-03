import '../../domain/entities/history_entry.dart';

class HistoryEntryModel {
  const HistoryEntryModel._();

  static Map<String, Object?> toJson(HistoryEntry e) => {
        'id': e.id,
        'title': e.title,
        'filePath': e.filePath,
        'bitrateKbps': e.bitrateKbps,
        'createdAt': e.createdAt.toIso8601String(),
        'sourceUrl': e.sourceUrl,
        'isClip': e.isClip,
      };

  static HistoryEntry fromJson(Map<String, dynamic> j) => HistoryEntry(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        filePath: j['filePath'] as String? ?? '',
        bitrateKbps: (j['bitrateKbps'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
        sourceUrl: j['sourceUrl'] as String?,
        isClip: j['isClip'] as bool? ?? false,
      );
}
