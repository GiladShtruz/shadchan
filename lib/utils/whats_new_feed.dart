/// "מה חדש אצלי" — a small, living feed of what happened around the user
/// lately: their own work and what the people in their contacts did that
/// matters to them.
///
/// **One feed for every kind of user, filtered by side.** Each event belongs
/// to the matchmaker's work ([WhatsNewSide.matchmaker]), to the user's own
/// card ([WhatsNewSide.personal]) or to both. A matchmaker who is not single
/// sees only matchmaking; a single who does not matchmake sees only their own
/// side; somebody who is both gets one mixed feed — never "כרווק" beside
/// "כשדכן".
///
/// **Not a notifications page** — there is none any more (2026-11-29). The
/// feed shows what gives a sense of things moving — recent ([freshFor]),
/// meaningful, one line each — and nothing technical (a sync, an app open, an
/// ordinary chat line). What is new to the user since their last visit
/// ([WhatsNewEvent.isNew]) comes first, by [WhatsNewFeed.priorityOf] and then
/// newest first; what they already saw stays below it, so it reads as a feed
/// rather than an unread list. Pure, so the rules are tested.
library;

/// Whose life an event is part of.
enum WhatsNewSide { matchmaker, personal, both }

/// What an event is about — decides its mark and where a tap goes.
enum WhatsNewKind {
  /// A matchmaker from the contacts joined שדכן.
  matchmakerJoined,

  /// A single friend started keeping a personal card.
  friendAddedCard,

  /// A friend approved access to their card.
  accessApproved,

  /// A matchmaker started sharing their database.
  shareOpened,

  /// A couple of mine started going out.
  coupleDating,

  /// A couple of mine got engaged / married.
  coupleEngaged,

  /// Ideas I opened today / this week (one aggregate line).
  ideasOpened,

  /// A friend updated their personal card.
  cardUpdated,

  /// A meaningful message: an idea or a card sent to me in a chat.
  message,

  /// Somebody asked for something that waits on me (access to my card).
  request,

  /// A friend of mine (a single) joined.
  friendJoined,

  /// A post from the שדכן team.
  news,

  /// An idea a matchmaker offered me / an idea between matchmakers approved.
  idea,

  /// **An idea for me, as a single** — a matchmaker sent "יש לי רעיון
  /// בשבילך" in the chat. Drawn larger than every other line.
  singleIdea,

  /// A matchmaker proposed an idea between their friend and mine, waiting
  /// for my decision (before it is approved it is not an idea of mine).
  proposal,

  /// A proposal became a shared idea of mine ("נוצר רעיון משותף חדש").
  sharedIdea,

  /// My card has not been looked at in a while.
  review,
}

/// One line of the feed.
class WhatsNewEvent {
  const WhatsNewEvent({
    required this.key,
    required this.kind,
    required this.side,
    required this.text,
    required this.at,
    this.route,
    this.personId,
    this.uid,
    this.secondPersonId,
    this.payload,
    this.isNew = false,
    this.detail,
  });

  /// Stable identity: two sources telling the same thing keep one line.
  final String key;
  final WhatsNewKind kind;
  final WhatsNewSide side;
  final String text;
  final DateTime at;

  /// Where a tap goes, when it is a plain route.
  final String? route;

  /// The friend in the database it is about (their face).
  final String? personId;

  /// The second side of a couple.
  final String? secondPersonId;

  /// The account it is about (a matchmaker, a chat partner).
  final String? uid;

  /// Anything else the screen needs to open it (an inbox item, a news id).
  final Object? payload;

  /// Not yet seen by the user — drawn on a soft ground with a dot and "חדש".
  final bool isNew;

  /// A second line, for the few events that need one ("יונתן שלח לך הצעה").
  final String? detail;

  WhatsNewEvent asNew(bool value) => value == isNew
      ? this
      : WhatsNewEvent(
          key: key,
          kind: kind,
          side: side,
          text: text,
          at: at,
          route: route,
          personId: personId,
          uid: uid,
          secondPersonId: secondPersonId,
          payload: payload,
          isNew: value,
          detail: detail,
        );

  bool visibleTo({required bool single, required bool matchmaker}) =>
      switch (side) {
        WhatsNewSide.both => true,
        WhatsNewSide.matchmaker => matchmaker,
        WhatsNewSide.personal => single,
      };
}

abstract final class WhatsNewFeed {
  /// How far back the feed looks.
  static const Duration freshFor = Duration(days: 14);

  /// Lines shown before "עוד".
  static const int shown = 5;

  /// The most the feed ever holds.
  static const int maxLines = 15;

  /// The server's notices the feed takes, by side. Everything else stays on
  /// the bell only (reminders, status reports, technical notices, alerts).
  static const Map<String, WhatsNewSide> inboxKinds = <String, WhatsNewSide>{
    'matchmakerJoined': WhatsNewSide.matchmaker,
    'cardCreated': WhatsNewSide.matchmaker,
    'accessApproved': WhatsNewSide.matchmaker,
    'shareOpened': WhatsNewSide.matchmaker,
    'ideaProposal': WhatsNewSide.matchmaker,
    'ideaProposalApproved': WhatsNewSide.matchmaker,
    'mazelTov': WhatsNewSide.matchmaker,
    'accessRequest': WhatsNewSide.personal,
    'shareOnwardRequest': WhatsNewSide.personal,
    'friendJoined': WhatsNewSide.personal,
    'personalNews': WhatsNewSide.personal,
  };

  static WhatsNewKind kindOfInbox(String kind) => switch (kind) {
    'matchmakerJoined' => WhatsNewKind.matchmakerJoined,
    'cardCreated' => WhatsNewKind.friendAddedCard,
    'accessApproved' => WhatsNewKind.accessApproved,
    'shareOpened' => WhatsNewKind.shareOpened,
    'ideaProposal' => WhatsNewKind.proposal,
    'ideaProposalApproved' => WhatsNewKind.sharedIdea,
    'mazelTov' => WhatsNewKind.coupleEngaged,
    'accessRequest' || 'shareOnwardRequest' => WhatsNewKind.request,
    'friendJoined' => WhatsNewKind.friendJoined,
    'personalNews' => WhatsNewKind.news,
    _ => WhatsNewKind.news,
  };

  /// The order of importance, 1 first:
  /// 1. an idea for me as a single; 2. a proposal waiting for my decision as
  /// a matchmaker; 3. anything else waiting for an answer from me; 4. a new
  /// access or share; 5. an idea moving; 6. friends and matchmakers who
  /// joined; 7. everything else.
  static int priorityOf(WhatsNewKind kind) => switch (kind) {
    WhatsNewKind.singleIdea => 1,
    WhatsNewKind.proposal => 2,
    WhatsNewKind.request => 3,
    WhatsNewKind.accessApproved || WhatsNewKind.shareOpened => 4,
    WhatsNewKind.sharedIdea ||
    WhatsNewKind.idea ||
    WhatsNewKind.coupleDating ||
    WhatsNewKind.coupleEngaged ||
    WhatsNewKind.ideasOpened ||
    WhatsNewKind.message => 5,
    WhatsNewKind.matchmakerJoined ||
    WhatsNewKind.friendJoined ||
    WhatsNewKind.friendAddedCard => 6,
    WhatsNewKind.cardUpdated || WhatsNewKind.news || WhatsNewKind.review => 7,
  };

  /// The small label that says which side of the user an event is about —
  /// only for somebody who is both, and only when the event belongs to one
  /// side: "בשבילך" (my own card) or "בשידוכים שלך" (my matchmaking).
  static String? labelOf(
    WhatsNewEvent e, {
    required bool single,
    required bool matchmaker,
  }) {
    if (!single || !matchmaker) return null;
    // An idea for me is unmistakable on its own; so is a couple of mine.
    if (e.kind == WhatsNewKind.singleIdea) return null;
    return switch (e.side) {
      WhatsNewSide.personal => 'בשבילך',
      WhatsNewSide.matchmaker => 'בשידוכים שלך',
      WhatsNewSide.both => null,
    };
  }

  /// "פתחת היום 3 רעיונות" / "פתחת השבוע 8 רעיונות" — one line for the
  /// ideas opened lately, null when there were none. [opened] are the
  /// creation times of the ideas the user opened.
  static WhatsNewEvent? ideasOpened(
    Iterable<DateTime> opened, {
    required DateTime now,
    String? femaleSuffix,
  }) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime weekAgo = today.subtract(const Duration(days: 6));
    int todayCount = 0;
    int weekCount = 0;
    DateTime? latest;
    for (final DateTime at in opened) {
      if (at.isAfter(now.add(const Duration(minutes: 1)))) continue;
      if (!at.isBefore(weekAgo)) {
        weekCount++;
        if (latest == null || at.isAfter(latest)) latest = at;
      }
      if (!at.isBefore(today)) todayCount++;
    }
    if (latest == null) return null;
    final String verb = 'פתחת${femaleSuffix ?? ''}';
    final String text = todayCount > 0 && todayCount == weekCount
        ? (todayCount == 1
              ? '$verb היום רעיון חדש'
              : '$verb היום $todayCount רעיונות')
        : todayCount > 0
        ? '$verb היום ${todayCount == 1 ? 'רעיון אחד' : '$todayCount רעיונות'}'
              ' · $weekCount השבוע'
        : weekCount == 1
        ? '$verb השבוע רעיון חדש'
        : '$verb השבוע $weekCount רעיונות';
    return WhatsNewEvent(
      key: 'ideasOpened',
      kind: WhatsNewKind.ideasOpened,
      side: WhatsNewSide.matchmaker,
      text: text,
      at: latest,
      route: '/matches',
    );
  }

  /// The feed: only what this user is (single, matchmaker or both) is
  /// about, only what is fresh, one line per [WhatsNewEvent.key], newest
  /// first, at most [maxLines].
  static List<WhatsNewEvent> build(
    Iterable<WhatsNewEvent> events, {
    required bool single,
    required bool matchmaker,
    DateTime? now,
  }) {
    final DateTime at = now ?? DateTime.now();
    final Map<String, WhatsNewEvent> byKey = <String, WhatsNewEvent>{};
    for (final WhatsNewEvent e in events) {
      if (!e.visibleTo(single: single, matchmaker: matchmaker)) continue;
      if (e.text.trim().isEmpty) continue;
      // A clock in the future is not news yet; an old event is not news.
      if (e.at.isAfter(at.add(const Duration(minutes: 5)))) continue;
      if (at.difference(e.at) > freshFor) continue;
      final WhatsNewEvent? known = byKey[e.key];
      if (known == null || e.at.isAfter(known.at)) {
        // Two sources of one line: new if either says so.
        byKey[e.key] = e.asNew(e.isNew || (known?.isNew ?? false));
      }
    }
    final List<WhatsNewEvent> list = byKey.values.toList()
      ..sort((WhatsNewEvent a, WhatsNewEvent b) {
        if (a.isNew != b.isNew) return a.isNew ? -1 : 1;
        final int byRank = priorityOf(a.kind).compareTo(priorityOf(b.kind));
        if (byRank != 0) return byRank;
        final int byTime = b.at.compareTo(a.at);
        return byTime != 0 ? byTime : a.key.compareTo(b.key);
      });
    return list.take(maxLines).toList();
  }
}
