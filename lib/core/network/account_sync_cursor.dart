import 'package:supabase_flutter/supabase_flutter.dart';

/// A checkpoint from rows actually committed locally, never from a device clock
/// or an unrelated WebSocket event. UUID breaks ties between equal timestamps.
class AccountSyncCursor {
  const AccountSyncCursor(this.updatedAt, this.id);

  final String updatedAt;
  final String id;

  Map<String, String> toJson() => {'updatedAt': updatedAt, 'id': id};

  static AccountSyncCursor? fromJson(Object? value) {
    if (value is! Map) return null;
    final updatedAt = value['updatedAt']?.toString() ?? '';
    final id = value['id']?.toString() ?? '';
    if (DateTime.tryParse(updatedAt) == null || id.isEmpty) return null;
    return AccountSyncCursor(updatedAt, id);
  }

  factory AccountSyncCursor.fromRow(Map<String, dynamic> row) =>
      AccountSyncCursor(row['updated_at'].toString(), row['id'].toString());
}

/// Keyset pagination avoids the API row cap and shifting OFFSET pages. A fixed
/// server-row boundary keeps a busy account from making a pass run forever.
class AccountSyncPages {
  static const tables = [
    'topics', 'courses', 'cards', 'review_states', 'card_examples',
  ];
  static const pageSize = 500;

  static Future<AccountSyncCursor?> upperBound(
    SupabaseClient client, String ownerId, String table,
  ) async {
    final rows = await client.from(table).select('id,updated_at')
        .eq('owner_id', ownerId)
        .order('updated_at', ascending: false)
        .order('id', ascending: false).limit(1);
    return rows.isEmpty ? null : AccountSyncCursor.fromRow(rows.first);
  }

  static Future<List<Map<String, dynamic>>> read(
    SupabaseClient client, String ownerId, String table,
    AccountSyncCursor? after, AccountSyncCursor through,
  ) async {
    if (!tables.contains(table)) throw ArgumentError.value(table, 'table');
    dynamic query = client.from(table).select().eq('owner_id', ownerId)
        .lte('updated_at', through.updatedAt);
    if (after != null) {
      query = query.or(
        'updated_at.gt.${after.updatedAt},'
        'and(updated_at.eq.${after.updatedAt},id.gt.${after.id})',
      );
    }
    final rows = await query
        .order('updated_at', ascending: true)
        .order('id', ascending: true)
        .limit(pageSize);
    return List<Map<String, dynamic>>.from(rows);
  }
}
