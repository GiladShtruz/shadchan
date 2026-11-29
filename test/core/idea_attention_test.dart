import 'package:flutter_test/flutter_test.dart';
import 'package:shadchan/models/match_idea.dart';
import 'package:shadchan/models/match_status_event.dart';
import 'package:shadchan/services/idea_attention.dart';
import 'package:shadchan/utils/enums.dart';

MatchIdea _idea(
  String id, {
  required DateTime created,
  DateTime? reminder,
  MatchStatus status = MatchStatus.idea,
}) => MatchIdea(
  id: id,
  personAId: '$id-a',
  personBId: '$id-b',
  status: status,
  currentHandler: CurrentHandler.me,
  createdAt: created,
  updatedAt: created,
  reminderDate: reminder,
);

void main() {
  final DateTime now = DateTime(2026, 11, 29, 12);

  List<AttentionItem> run(
    List<MatchIdea> ideas, {
    List<MatchStatusEvent> events = const <MatchStatusEvent>[],
    Map<String, String> handled = const <String, String>{},
    Map<String, String> shared = const <String, String>{},
  }) => IdeaAttention.compute(
    matches: ideas,
    statusEvents: events,
    sharedWith: (String id) => shared[id],
    handledKeys: handled,
    now: now,
  );

  test('a due reminder lifts its idea with a stable key and a plain reason', () {
    final DateTime due = DateTime(2026, 11, 29);
    final List<AttentionItem> a = run(<MatchIdea>[
      _idea(
        'x',
        created: now.subtract(const Duration(days: 40)),
        reminder: due,
      ),
      _idea('later', created: now, reminder: now.add(const Duration(days: 3))),
    ]);
    expect(a.map((AttentionItem i) => i.match.id), <String>['x']);
    expect(a.single.key, 'idea_recheck:x:${due.millisecondsSinceEpoch}');
    expect(a.single.reason, 'הגיע הזמן לבדוק מה קורה');
    // The same occurrence computed again is the same key — never a second one.
    expect(
      run(<MatchIdea>[
        _idea(
          'x',
          created: now.subtract(const Duration(days: 40)),
          reminder: due,
        ),
      ]).single.key,
      a.single.key,
    );
  });

  test('opening the newest occurrence puts it back; a new one lifts again', () {
    final DateTime due = DateTime(2026, 11, 28);
    final MatchIdea idea = _idea(
      'x',
      created: now.subtract(const Duration(days: 40)),
      reminder: due,
    );
    final String key = run(<MatchIdea>[idea]).single.key;
    expect(
      run(<MatchIdea>[idea], handled: <String, String>{'x': key}),
      isEmpty,
    );
    // The next due date is a new occurrence.
    final MatchIdea next = _idea(
      'x',
      created: idea.createdAt,
      reminder: DateTime(2026, 11, 29),
    );
    expect(
      run(<MatchIdea>[next], handled: <String, String>{'x': key}),
      hasLength(1),
    );
  });

  test('a shared idea is news with its partner named, a closed idea never', () {
    final List<AttentionItem> a = run(
      <MatchIdea>[
        _idea('s', created: now.subtract(const Duration(hours: 2))),
        _idea(
          'c',
          created: now.subtract(const Duration(hours: 1)),
          status: MatchStatus.rejected,
        ),
      ],
      shared: <String, String>{'s': 'יונתן', 'c': 'יונתן'},
    );
    expect(a.single.match.id, 's');
    expect(a.single.reason, 'רעיון חדש משותף עם יונתן');
    expect(a.single.kind, AttentionKind.shared);
  });

  test('back from waiting is news; four waiting, one opened, three stay', () {
    final List<MatchIdea> ideas = <MatchIdea>[
      for (int i = 0; i < 4; i++)
        _idea('w$i', created: now.subtract(const Duration(days: 60))),
    ];
    final List<MatchStatusEvent> events = <MatchStatusEvent>[
      for (int i = 0; i < 4; i++)
        MatchStatusEvent(
          id: 'e$i',
          matchId: 'w$i',
          fromStatus: MatchStatus.unavailable,
          toStatus: MatchStatus.idea,
          createdAt: now.subtract(Duration(hours: i + 1)),
          automatic: true,
        ),
    ];
    final List<AttentionItem> all = run(ideas, events: events);
    expect(all, hasLength(4));
    expect(all.first.match.id, 'w0'); // newest first
    final List<AttentionItem> after = run(
      ideas,
      events: events,
      handled: <String, String>{'w0': all.first.key},
    );
    expect(after.map((AttentionItem i) => i.match.id), <String>[
      'w1',
      'w2',
      'w3',
    ]);
  });

  test('the dot is for what happened after the page was last entered', () {
    final List<AttentionItem> a = run(
      <MatchIdea>[_idea('s', created: now.subtract(const Duration(hours: 2)))],
      shared: <String, String>{'s': 'רונית'},
    );
    expect(
      IdeaAttention.tabDot(a, seenAt: now.subtract(const Duration(days: 1))),
      isTrue,
    );
    expect(IdeaAttention.tabDot(a, seenAt: now), isFalse);
    expect(
      IdeaAttention.tabDot(const <AttentionItem>[], seenAt: null),
      isFalse,
    );
  });
}
