import 'package:hive/hive.dart';
import 'package:shadchan/services/home_board_store.dart';

/// When "מה חדש אצלי" was last looked at — on any phone of the account.
///
/// A synced setting, so a line seen on one phone is not "חדש" on the other.
/// An event that happened after it is new; the feed takes the value at the
/// start of a visit and moves it forward a frame later, so what was new is
/// marked for the whole of that visit and not on the next.
abstract final class WhatsNewSeen {
  static const String key = 'whatsNew.seenAt';

  static DateTime? get at {
    if (!Hive.isBoxOpen('settings')) return null;
    final Object? raw = Hive.box<dynamic>('settings').get(key);
    return raw is String ? DateTime.tryParse(raw) : null;
  }

  static void mark([DateTime? when]) {
    persistHomeSetting(key, (when ?? DateTime.now()).toIso8601String());
  }
}
