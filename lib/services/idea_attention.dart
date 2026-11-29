import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:shadchan/models/match_idea.dart';
import 'package:shadchan/models/match_status_event.dart';
import 'package:shadchan/providers/match_repository.dart';
import 'package:shadchan/services/home_board_store.dart';
import 'package:shadchan/services/shared_ideas.dart';
import 'package:shadchan/utils/enums.dart';

/// Why an idea sits at the head of הרעיונות שלי.
enum AttentionKind {
  /// Its reminder came due — "הגיע הזמן לבדוק מה קורה".
  recheck,

  /// It was opened with another matchmaker (approved from a chat offer) or
  /// with a partner.
  shared,

  /// It came back from "בהמתנה" by itself (a side is free again).
  reopened,
}

/// One idea that needs the matchmaker, and why.
@immutable
class AttentionItem {
  const AttentionItem({
    required this.match,
    required this.kind,
    required this.key,
    required this.at,
    required this.reason,
  });

  final MatchIdea match;
  final AttentionKind kind;

  /// Stable per occurrence — `idea_recheck:<id>:<due>`, `idea_shared:<id>`,
  /// `idea_reopened:<id>:<event>`. Opening the idea records this key, so the
  /// same occurrence never lifts it again, however often the list is built;
  /// a *new* occurrence (the next due date) has a new key and does.
  final String key;

  /// When it happened — newer than the moment the ideas page was last
  /// entered means the tab carries its dot.
  final DateTime at;

  /// The small line on the card saying why it is up here.
  final String reason;
}

/// **The ideas tab's own sense of "new"** (2026-11-29) — replacing the
/// reminders that used to arrive as notifications.
///
/// Three states, kept apart on purpose:
/// * an attention occurrence exists (derived from the records — never
///   stored, so it cannot drift from them);
/// * the ideas page was entered after it ([sectionSeenAt]) — the tab's dot
///   goes, the ideas stay lifted;
/// * the idea itself was opened ([markOpened]) — it goes back to its own
///   place by last update.
///
/// Both pieces of state are **synced settings**, so entering the page on one
/// phone clears the dot on the other, and opening an idea on one puts it back
/// in place on both.
abstract final class IdeaAttention {
  static const String seenKey = 'ideas.sectionSeenAt';
  static const String handledKey = 'ideas.attentionHandled';

  /// How long a reopened or shared idea counts as news if nobody opens it.
  static const Duration freshFor = Duration(days: 30);

  /// Bumped on every change of the state below — the bar's dot listens.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static Map<String, String>? _handled;
  static DateTime? _seen;
  static bool _seenRead = false;

  static Box<dynamic>? get _box =>
      Hive.isBoxOpen('settings') ? Hive.box<dynamic>('settings') : null;

  /// idea id → the attention key last dealt with.
  static Map<String, String> get handled {
    final Map<String, String>? cached = _handled;
    if (cached != null) return cached;
    final Map<String, String> out = <String, String>{};
    final Object? raw = _box?.get(handledKey);
    if (raw is String && raw.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final MapEntry<dynamic, dynamic> e in decoded.entries) {
            if (e.key is String && e.value is String) {
              out[e.key as String] = e.value as String;
            }
          }
        }
      } catch (_) {}
    }
    return _handled = out;
  }

  /// The last time the ideas page was entered, on any phone of the account.
  static DateTime? get sectionSeenAt {
    if (_seenRead) return _seen;
    _seenRead = true;
    final Object? raw = _box?.get(seenKey);
    return _seen = raw is String ? DateTime.tryParse(raw) : null;
  }

  /// Entering the ideas page: the tab's dot goes. The ideas stay lifted.
  static void markSectionSeen([DateTime? at]) {
    final DateTime now = at ?? DateTime.now();
    _seen = now;
    _seenRead = true;
    persistHomeSetting(seenKey, now.toIso8601String());
    revision.value++;
  }

  /// Opening (or swiping aside) one idea: it goes back to its place.
  static void markOpened(String ideaId, String key) {
    if (handled[ideaId] == key) return;
    final Map<String, String> next = <String, String>{...handled, ideaId: key};
    _save(next);
  }

  /// Puts an idea back on top — the undo of a swipe.
  static void restore(String ideaId, String? previousKey) {
    final Map<String, String> next = <String, String>{...handled};
    if (previousKey == null) {
      next.remove(ideaId);
    } else {
      next[ideaId] = previousKey;
    }
    _save(next);
  }

  /// A deleted idea leaves nothing behind.
  static void forget(String ideaId) {
    if (!handled.containsKey(ideaId)) return;
    _save(<String, String>{...handled}..remove(ideaId));
  }

  static void _save(Map<String, String> next) {
    // Kept small: only ideas that still exist matter, and the map is pruned
    // by [compute]'s callers through [forget]; 500 is a safety ceiling.
    if (next.length > 500) {
      final List<String> keys = next.keys.toList();
      for (final String k in keys.take(next.length - 500)) {
        next.remove(k);
      }
    }
    _handled = next;
    persistHomeSetting(handledKey, jsonEncode(next));
    revision.value++;
  }

  /// The account's settings changed under us (another phone): read again.
  static void forgetCache() {
    _handled = null;
    _seen = null;
    _seenRead = false;
    revision.value++;
  }

  /// Every idea that needs attention right now, newest first — one row per
  /// idea (its most recent occurrence), only ideas that are still live, and
  /// only occurrences not yet dealt with.
  static List<AttentionItem> compute({
    required Iterable<MatchIdea> matches,
    required Iterable<MatchStatusEvent> statusEvents,
    required String? Function(String matchId) sharedWith,
    Map<String, String>? handledKeys,
    DateTime? now,
  }) {
    final DateTime clock = now ?? DateTime.now();
    final Map<String, String> done = handledKeys ?? handled;
    final DateTime endOfToday = DateTime(
      clock.year,
      clock.month,
      clock.day,
      23,
      59,
      59,
    );
    final DateTime freshFrom = clock.subtract(freshFor);

    // The newest "came back from waiting" per idea.
    final Map<String, MatchStatusEvent> reopened = <String, MatchStatusEvent>{};
    for (final MatchStatusEvent e in statusEvents) {
      final bool back =
          e.fromStatus == MatchStatus.unavailable &&
          (e.toStatus == MatchStatus.idea ||
              e.toStatus == MatchStatus.checking);
      if (!back || e.createdAt.isBefore(freshFrom)) continue;
      final MatchStatusEvent? seen = reopened[e.matchId];
      if (seen == null || e.createdAt.isAfter(seen.createdAt)) {
        reopened[e.matchId] = e;
      }
    }

    final List<AttentionItem> out = <AttentionItem>[];
    for (final MatchIdea m in matches) {
      if (m.status.isArchived) continue;
      final List<AttentionItem> candidates = <AttentionItem>[];
      final DateTime? due = m.reminderDate;
      if (due != null && !due.isAfter(endOfToday)) {
        final String note = (m.reminderNote ?? '').trim();
        candidates.add(
          AttentionItem(
            match: m,
            kind: AttentionKind.recheck,
            key: 'idea_recheck:${m.id}:${due.millisecondsSinceEpoch}',
            at: due,
            reason: note.isEmpty || note == MatchRepository.defaultReminderNote
                ? 'הגיע הזמן לבדוק מה קורה'
                : 'הגיע הזמן לבדוק: $note',
          ),
        );
      }
      final String? partner = sharedWith(m.id);
      if (partner != null && !m.createdAt.isBefore(freshFrom)) {
        candidates.add(
          AttentionItem(
            match: m,
            kind: AttentionKind.shared,
            key: 'idea_shared:${m.id}',
            at: m.createdAt,
            reason: partner.isEmpty
                ? 'רעיון חדש משותף עם שדכן/ית'
                : 'רעיון חדש משותף עם $partner',
          ),
        );
      }
      final MatchStatusEvent? back = reopened[m.id];
      if (back != null) {
        candidates.add(
          AttentionItem(
            match: m,
            kind: AttentionKind.reopened,
            key: 'idea_reopened:${m.id}:${back.id}',
            at: back.createdAt,
            reason: 'חזר מהמתנה · ממתין לפעולה שלך',
          ),
        );
      }
      if (candidates.isEmpty) continue;
      // The newest occurrence decides. Opened → in place, and an older one
      // that was never opened does not lift it again; a newer one does.
      candidates.sort(
        (AttentionItem a, AttentionItem b) => b.at.compareTo(a.at),
      );
      final AttentionItem newest = candidates.first;
      if (done[m.id] == newest.key) continue;
      out.add(newest);
    }
    out.sort((AttentionItem a, AttentionItem b) => b.at.compareTo(a.at));
    return out;
  }

  static Object? _memoKey;
  static List<AttentionItem> _memo = const <AttentionItem>[];

  /// [compute] over the repository, memoised per change of the ideas, the
  /// state above, the shared-idea links and the day — the bar asks on every
  /// rebuild.
  static List<AttentionItem> of(
    MatchRepository repository, {
    Set<String> keepOnTop = const <String>{},
  }) {
    final DateTime now = DateTime.now();
    final Object key = Object.hash(
      repository.revision,
      revision.value,
      SharedIdeas.revision.value,
      DateTime(now.year, now.month, now.day),
      Object.hashAllUnordered(keepOnTop),
    );
    if (key == _memoKey) return _memo;
    _memoKey = key;
    final Map<String, String> done = keepOnTop.isEmpty
        ? handled
        : (<String, String>{...handled}
            ..removeWhere((String id, _) => keepOnTop.contains(id)));
    return _memo = compute(
      matches: repository.getAll(),
      statusEvents: repository.getAllStatusEvents(),
      sharedWith: (String id) => SharedIdeas.forMatch(id)?.partnerName,
      handledKeys: done,
      now: now,
    );
  }

  /// Whether the tab carries its dot: something happened after the page was
  /// last entered.
  static bool tabDot(List<AttentionItem> items, {DateTime? seenAt}) {
    final DateTime? seen = seenAt ?? sectionSeenAt;
    if (items.isEmpty) return false;
    if (seen == null) return true;
    return items.any((AttentionItem i) => i.at.isAfter(seen));
  }

  /// Test seam.
  @visibleForTesting
  static void resetForTest() {
    _handled = null;
    _seen = null;
    _seenRead = false;
    _memoKey = null;
  }
}
