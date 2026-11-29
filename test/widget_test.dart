import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadchan/widgets/home_week_block.dart';
import 'package:shadchan/services/idea_attention.dart';
import 'package:shadchan/widgets/shell_bottom_bar.dart';
import 'package:shadchan/providers/personal_area_provider.dart';
import 'package:shadchan/services/account_sync_ledger.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:shadchan/app.dart';
import 'package:shadchan/dialogs/details_message_dialog.dart';
import 'package:shadchan/dialogs/hidden_contacts_dialog.dart';
import 'package:shadchan/dialogs/person_card_viewer.dart';
import 'package:shadchan/widgets/home_community_link.dart';
import 'package:shadchan/widgets/idea_actions.dart';
import 'package:shadchan/dialogs/person_picker_sheet.dart';
import 'package:shadchan/dialogs/quick_update_dialog.dart';
import 'package:shadchan/utils/app_colors.dart';
import 'package:shadchan/widgets/app_glyphs.dart';
import 'package:shadchan/utils/app_icons.dart';
import 'package:shadchan/widgets/accent_stripe.dart';
import 'package:shadchan/widgets/home_app_bar.dart';
import 'package:shadchan/widgets/home_panels.dart';
import 'package:shadchan/widgets/home_add_hub.dart';
import 'package:shadchan/widgets/match_idea_card.dart';
import 'package:shadchan/widgets/shadchan_app_bar.dart';
import 'package:shadchan/widgets/person_avatar.dart';
import 'package:shadchan/utils/enums.dart';
import 'package:shadchan/models/match_idea.dart';
import 'package:shadchan/models/match_note.dart';
import 'package:shadchan/models/person.dart';
import 'package:shadchan/providers/account_provider.dart';
import 'package:shadchan/providers/community_provider.dart';
import 'package:shadchan/providers/match_repository.dart';
import 'package:shadchan/providers/person_repository.dart';
import 'package:shadchan/screens/home_screen.dart';
import 'package:shadchan/screens/board_screen.dart';
import 'package:shadchan/widgets/activity_figure_row.dart';
import 'package:shadchan/providers/support_inbox_provider.dart';
import 'package:shadchan/providers/sync_provider.dart';
import 'package:shadchan/providers/tips_provider.dart';
import 'package:shadchan/providers/theme_mode_provider.dart';
import 'package:shadchan/providers/card_access_provider.dart';
import 'package:shadchan/providers/inbox_provider.dart';
import 'package:shadchan/utils/phone_identity.dart';
import 'package:shadchan/providers/personal_card_provider.dart';
import 'package:shadchan/providers/user_profile_provider.dart';
import 'package:shadchan/screens/person_extended_edit_screen.dart';
import 'package:shadchan/screens/privacy_overview_screen.dart';
import 'package:shadchan/screens/profile_screen.dart';
import 'package:shadchan/services/contacts_import_service.dart';
import 'package:shadchan/services/home_board_store.dart';
import 'package:shadchan/dialogs/app_menu.dart';
import 'package:shadchan/screens/person_detail_screen.dart';
import 'package:shadchan/services/workspace_store.dart';
import 'package:shadchan/utils/app_router.dart';
import 'package:shadchan/widgets/search_results_panel.dart';

void main() {
  late Directory hiveDirectory;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    hiveDirectory = await Directory.systemTemp.createTemp('shadchan_test_');
    Hive.init(hiveDirectory.path);

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(PersonAdapter());
    }
    if (!Hive.isAdapterRegistered(14)) {
      Hive.registerAdapter(RegionAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(MatchIdeaAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(MatchNoteAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(GenderAdapter());
    }
    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(ReligiousLevelAdapter());
    }
    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(MatchStatusAdapter());
    }
    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(CurrentHandlerAdapter());
    }
    if (!Hive.isAdapterRegistered(7)) {
      Hive.registerAdapter(ProfileStatusAdapter());
    }

    await Hive.openBox<Person>('people');
    await Hive.openBox<MatchIdea>('matches');
    await Hive.openBox<MatchNote>('match_notes');
    final Box<dynamic> settings = await Hive.openBox<dynamic>('settings');
    // This device has read its account once, as every installed phone has:
    // otherwise a not-yet-onboarded test would open on "טוענים את המאגר שלך".
    await (await Hive.openBox<dynamic>(AccountSyncLedger.boxName)).putAll(
      <String, Object?>{
        'meta.initialPullDone': true,
        'meta.version': AccountSyncLedger.version,
      },
    );

    // Mark onboarding as completed so the app lands on the main shell instead
    // of the welcome screen.
    await settings.put('userName', 'בודק');
    await settings.put('userGender', 'male');
    await settings.put('userIsSingle', false);
    // And an account on the device, for the same reason: the sign-in gate is
    // in front of everything now, so without this every test here would open
    // on it. The gate itself is covered by `sign_in_gate_test.dart`.
    await settings.put('signIn.hasAccount', 'true');
    await settings.put('signIn.promptAnswered', 'true');
    // The WhatsApp updates group is offered on the first launch of a fresh
    // install, as a dialog over whatever screen is open — which swallows the
    // taps of any test that happens to run before something else has answered
    // it. Answered here so every test in this file starts from the same place,
    // whether it is run alone or after four hundred others.
    await settings.put('community.inWhatsAppGroup', 'true');
    // The one-time tips on "הוספת אנשי קשר" and on the first profile opened
    // would otherwise land on whichever test gets there first and push its
    // content down. They are covered by `first_visit_tip_test.dart`.
    await settings.put('firstVisit.addFriends', 'true');
    await settings.put('firstVisit.friendProfile', 'true');
  });

  setUp(() async {
    await Hive.box<Person>('people').clear();
    await Hive.box<MatchIdea>('matches').clear();
    await Hive.box<MatchNote>('match_notes').clear();
    final Box<dynamic> settings = Hive.box<dynamic>('settings');
    await settings.put('userIsSingle', false);
    await settings.delete('userPersonalCard');
    await settings.delete('userPersonalCardPhotos');
    // התאמות opens as rows unless a test turns the squares on itself.
    await settings.delete('suggestions.grid');
    AppRouter.router.go('/home');
  });

  tearDownAll(() async {
    await Hive.close();
    if (await hiveDirectory.exists()) {
      await hiveDirectory.delete(recursive: true);
    }
  });

  testWidgets('App shows the bottom navigation tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());

    await tester.pumpAndSettle();

    expect(find.text('בית'), findsWidgets);
    // The bar's short names (2026-11-21): "המאגר" and "רעיונות".
    expect(find.text('המאגר'), findsWidgets);
    expect(find.text('רעיונות'), findsWidgets);
  });

  testWidgets('Onboarding asks how the app will be used — three answers', (
    WidgetTester tester,
  ) async {
    final Box<dynamic> settings = Hive.box<dynamic>('settings');
    await tester.runAsync(() => settings.delete('userIsSingle'));
    await tester.runAsync(() => settings.delete('workspace.entry'));
    WorkspaceStore.resetForTest();
    // The first-launch welcome sits in front of the profile form; this test is
    // about the form, so it starts from an install that has already read it.
    await tester.runAsync(() => settings.put('userSeenIntro', true));
    AppRouter.router.go('/onboarding');

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'שם פרטי'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'שם משפחה'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'שם פרטי'), 'רבקה');
    await tester.enterText(find.widgetWithText(TextField, 'שם משפחה'), 'כהן');
    await tester.pump();

    expect(find.text('איך תרצה להשתמש בשדכן?'), findsOneWidget);
    expect(find.text('רווק'), findsOneWidget);
    expect(find.text('שדכן'), findsOneWidget);
    expect(find.text('רווק וגם שדכן'), findsOneWidget);
    // The marital question and the "add a card to the personal area" line
    // are gone: the answer here is the capability.
    expect(find.text('מה המצב האישי שלך?'), findsNothing);
    expect(find.text('הוספת כרטיס אישי לאזור האישי'), findsNothing);
    // The button is never dead: pressing it says what is missing.
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'יאללה, מתחילים!'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'יאללה, מתחילים!'));
    await tester.pumpAndSettle();
    expect(find.text('צריך לבחור איך להשתמש בשדכן'), findsOneWidget);

    await tester.ensureVisible(find.text('שדכן'));
    await tester.pump();
    await tester.tap(find.text('שדכן'));
    await tester.pump();
    expect(find.text('צריך לבחור איך להשתמש בשדכן'), findsNothing);
  });

  testWidgets('Onboarding marks a missing name in red instead of blocking', (
    WidgetTester tester,
  ) async {
    final Box<dynamic> settings = Hive.box<dynamic>('settings');
    await tester.runAsync(() => settings.delete('userIsSingle'));
    await tester.runAsync(() => settings.put('userSeenIntro', true));
    AppRouter.router.go('/onboarding');

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    // Only half the name — the case that used to leave the matchmaker pressing
    // a grey button with no explanation.
    await tester.enterText(find.widgetWithText(TextField, 'שם פרטי'), 'רבקה');
    await tester.pump();

    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'יאללה, מתחילים!'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'יאללה, מתחילים!'));
    await tester.pumpAndSettle();

    expect(find.text('צריך למלא שם משפחה'), findsOneWidget);
    expect(find.text('צריך למלא שם פרטי'), findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'שם משפחה'), 'כהן');
    await tester.pump();
    expect(find.text('צריך למלא שם משפחה'), findsNothing);
  });

  testWidgets('The account section explains itself when Firebase is down', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildProfileTestApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('חשבון'), 200);
    await tester.pumpAndSettle();

    // Without Firebase there is no sign-in button to offer — a tap could only
    // fail — so the row says why instead of pretending to work.
    expect(find.text('החיבור לחשבון אינו זמין כרגע'), findsOneWidget);
    expect(find.text('התחברות לחשבון'), findsNothing);
    expect(find.text('יציאה מהחשבון'), findsNothing);
    expect(
      tester
          .widget<ListTile>(
            find.widgetWithText(ListTile, 'החיבור לחשבון אינו זמין כרגע'),
          )
          .enabled,
      isFalse,
    );
  });

  testWidgets(
    'The privacy screen offers the community erasure and no backup erasure',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildProfileTestApp(home: const PrivacyOverviewScreen()),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('מדיניות הפרטיות המלאה'), 300);
      await tester.pumpAndSettle();

      // The database lives in the account now; erasing it is deleting the
      // account, which has its own page. There is no "backup" to delete.
      expect(find.text('מחיקת הגיבוי בענן'), findsNothing);
      expect(find.text('מחיקת הנתונים שלי מהקהילה'), findsOneWidget);
      expect(find.textContaining('אפשר לבקש למחוק'), findsNothing);
    },
  );

  testWidgets('The profile carries the card only for somebody who keeps one', (
    WidgetTester tester,
  ) async {
    final Box<dynamic> settings = Hive.box<dynamic>('settings');

    await tester.pumpWidget(_buildProfileTestApp());
    await tester.pumpAndSettle();

    // "השימוש שלי בשדכן" replaces the old status line and area button.
    expect(find.textContaining('· שינוי'), findsNothing);
    expect(find.text('למעבר לאזור האישי'), findsNothing);
    await tester.scrollUntilVisible(find.text('השימוש שלי בשדכן'), 200);
    expect(find.text('יש לי כרטיס אישי'), findsOneWidget);
    // Without a card there is nothing to create or manage.
    expect(find.text('יצירת הכרטיס שלי'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => settings.put('userIsSingle', true));
    await tester.pumpWidget(_buildProfileTestApp());
    await tester.pumpAndSettle();
    // The card's part of the same profile — no area to switch to.
    expect(find.text('יצירת הכרטיס שלי'), findsOneWidget);
    expect(find.text('למעבר לאזור האישי'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => settings.put('userIsSingle', false));
  });

  testWidgets('The owner card editor has no matchmaker-only areas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _buildProfileTestApp(home: const PersonExtendedEditScreen.ownerCard()),
    );
    await tester.pumpAndSettle();

    expect(find.text('הכרטיס שלי'), findsOneWidget);
    expect(find.text('כרטיסייה לשליחה'), findsOneWidget);
    // The matchmaker's own notes and go-between never belong to the card.
    expect(find.text('הערות אישיות – לעיניי בלבד'), findsNothing);
    expect(find.text('איש קשר להעברת הצעות'), findsNothing);
    // A date of birth instead of an age, and no phone field.
    expect(find.text('תאריך לידה'), findsOneWidget);
    expect(find.text('גיל'), findsNothing);
    expect(find.text('טלפון'), findsNothing);
    // "סגנון דתי" is headed once, not twice.
    expect(find.text('סגנון דתי'), findsOneWidget);
    // No "עיר מועדפת" anywhere.
    expect(find.text('עיר מועדפת'), findsNothing);
  });

  test('Personal card photo order is stored exactly as arranged', () async {
    final UserProfileProvider profile = UserProfileProvider(
      Hive.box<dynamic>('settings'),
    );
    await profile.setPersonalCardContent(
      text: 'כרטיס עם גלריה',
      photoPaths: const <String>['second.jpg', 'primary.jpg', 'third.jpg'],
    );

    expect(profile.personalCard, 'כרטיס עם גלריה');
    expect(profile.personalCardPhotos, const <String>[
      'second.jpg',
      'primary.jpg',
      'third.jpg',
    ]);
  });

  test('Bottom navigation includes primary paths and person profiles', () {
    expect(shouldShowBottomNavigationBar('/home'), isTrue);
    expect(shouldShowBottomNavigationBar('/people'), isTrue);
    expect(shouldShowBottomNavigationBar('/matches'), isTrue);
    expect(shouldShowBottomNavigationBar('/people/person-id'), isTrue);
    expect(shouldShowBottomNavigationBar('/people/add'), isFalse);
    expect(shouldShowBottomNavigationBar('/people/import'), isFalse);
    expect(shouldShowBottomNavigationBar('/matches/add'), isFalse);
    expect(shouldShowBottomNavigationBar('/dashboard'), isFalse);
    expect(shouldShowBottomNavigationBar('/profile'), isTrue);
    expect(shouldShowBottomNavigationBar('/profile/settings'), isFalse);
    expect(shouldShowBottomNavigationBar('/chats'), isTrue);
    expect(shouldShowBottomNavigationBar('/chats/a_b'), isFalse);
  });

  testWidgets('Manual add uses the current card design without Mazel Tov', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/people/add');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('הוספת כרטיס'), findsOneWidget);
    expect(find.text('חבר חדש למאגר'), findsOneWidget);
    expect(find.text('הכרטיס והתמונות'), findsOneWidget);
    expect(find.text('פרטים אישיים'), findsOneWidget);
    expect(find.text('פנוי'), findsOneWidget);
    expect(find.text('תפוס'), findsOneWidget);
    expect(find.text('בהפסקה'), findsOneWidget);
    expect(find.text('מזל טוב'), findsNothing);
    expect(find.textContaining('🟢'), findsNothing);
    expect(find.textContaining('🔴'), findsNothing);
    expect(find.textContaining('🟡'), findsNothing);
    expect(tester.takeException(), isNull);
    // Let the form's non-fatal Firebase warm-up timeout finish in fake time.
    await tester.pump(const Duration(seconds: 31));
  });

  testWidgets(
    'Person profile keeps app navigation and expands its card inline',
    (WidgetTester tester) async {
      // A phone-sized screen: the profile's photo strip sits above the
      // actions, and the default 800x600 test surface cuts them off.
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final DateTime now = DateTime(2026, 7, 27);
      final Person profile = Person(
        id: 'profile-person',
        firstName: 'הלל',
        lastName: 'אבולעפיה',
        gender: Gender.male,
        phone: '0501111111',
        manualAge: 27,
        description: 'שורה ראשונה\nשורה שנייה\nסוף הכרטיס המלא',
        createdAt: now,
        updatedAt: now,
      );
      final Person other = Person(
        id: 'other-person',
        firstName: 'כרמל',
        lastName: 'לוי',
        gender: Gender.female,
        phone: '0522222222',
        manualAge: 25,
        createdAt: now,
        updatedAt: now,
      );
      final MatchIdea match = _testMatch(
        id: 'profile-match',
        personAId: profile.id,
        personBId: other.id,
        now: now,
      );
      await tester.runAsync(() async {
        await Hive.box<Person>('people').put(profile.id, profile);
        await Hive.box<Person>('people').put(other.id, other);
        await Hive.box<MatchIdea>('matches').put(match.id, match);
      });

      await tester.pumpWidget(_buildTestApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      AppRouter.router.go('/people/${profile.id}');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('בית'), findsOneWidget);
      expect(find.text('המאגר'), findsOneWidget);
      expect(find.text('רעיונות'), findsOneWidget);
      expect(find.text('הלל'), findsOneWidget);
      expect(find.text('התאמות'), findsOneWidget);
      expect(find.text('הוספת רעיון'), findsOneWidget);
      expect(find.text('הכרטיס שלו'), findsNothing);
      // The card sits on top — name, text, and "עריכה" / "שיתוף" along its
      // foot — then the status banner, then exactly three action tiles.
      expect(find.text('הלל אבולעפיה'), findsWidgets);
      expect(find.textContaining('סוף הכרטיס המלא'), findsOneWidget);
      expect(find.text('עריכה'), findsOneWidget);
      expect(find.text('שיתוף'), findsOneWidget);
      expect(find.text('סטטוס'), findsOneWidget);
      expect(find.text('שיתוף כרטיס'), findsNothing);
      expect(find.byTooltip('עריכת פרטי המועמד'), findsNothing);

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('עריכת כרטיס'), findsNothing);
      // The menu's own "עריכה", drawn in the overlay above the card's button.
      expect(find.text('עריכה'), findsNWidgets(2));
      await tester.tap(find.text('עריכה').last);
      await tester.pumpAndSettle();
      expect(find.text('עריכת כרטיס'), findsOneWidget);
      expect(find.text('שם פרטי'), findsOneWidget);
      expect(find.text('עיר / יישוב'), findsOneWidget);
      // The page is a stack of collapsible areas; the basics start open and
      // the rest are one tap away.
      expect(find.text('כרטיסייה לשליחה'), findsOneWidget);
      expect(find.text('תמונות'), findsWidgets);
      for (final String area in <String>[
        'מה המועמד מחפש',
        'הערות אישיות – לעיניי בלבד',
        'איש קשר להעברת ההצעה',
      ]) {
        for (int i = 0; i < 12 && find.text(area).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -260));
          await tester.pump();
        }
        expect(find.text(area), findsOneWidget);
      }
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('עריכת כרטיס'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ModalBarrier).last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('הוספת רעיון').first);
      await tester.tap(find.text('הוספת רעיון').first);
      await tester.pumpAndSettle();
      // No screen in between any more. "מתוך המאגר או מחוץ למאגר" was a
      // question the next screen already answers: the picker searches the
      // whole database and carries "הוספת שם מחוץ למאגר" along its bottom.
      expect(find.byType(PersonPickerSheet), findsOneWidget);
      expect(find.text('בחירת בחורה'), findsWidgets);
      expect(find.text('הוספת שם מחוץ למאגר'), findsOneWidget);
      Navigator.of(tester.element(find.byType(PersonPickerSheet))).pop();
      await tester.pumpAndSettle();
      AppRouter.router.go('/people/${profile.id}');
      await tester.pumpAndSettle();

      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pump();
      // "עריכה" on the card opens the card's one editor.
      await tester.ensureVisible(find.text('עריכה'));
      await tester.tap(find.text('עריכה'));
      await tester.pumpAndSettle();
      expect(find.text('עריכת כרטיס'), findsOneWidget);
      Navigator.of(tester.element(find.text('עריכת כרטיס'))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(PersonCardViewer), findsNothing);

      // Every idea ever opened for this person, not only the live ones — the
      // heading counts the lot. See `_IdeasSection`.
      await tester.scrollUntilVisible(
        find.text('רעיונות (1)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('כרמל לוי'), findsOneWidget);
      // Every idea row carries the same pair of buttons: a card from one side
      // to the other, and a chat with either side.
      expect(find.byTooltip('שיתוף כרטיס'), findsOneWidget);
      expect(find.byTooltip('WhatsApp'), findsOneWidget);
    },
  );

  testWidgets('The profile lists every idea, open first, and folds past five', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2026, 8, 20);
    final Person subject = _testPerson(
      id: 'ideas-subject',
      firstName: 'הלל',
      lastName: 'אבולעפיה',
      gender: Gender.male,
      age: 27,
      now: now,
    );

    // Seven ideas across all three shelves, deliberately written in an order
    // that is neither the enum's nor the display order: the section has to be
    // the thing that sorts them.
    const List<(String, MatchStatus)> plan = <(String, MatchStatus)>[
      ('closed-a', MatchStatus.rejected),
      ('waiting-a', MatchStatus.unavailable),
      ('open-a', MatchStatus.idea),
      ('closed-b', MatchStatus.dated),
      ('open-b', MatchStatus.checking),
      ('open-c', MatchStatus.dating),
      ('waiting-b', MatchStatus.unavailable),
    ];

    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(subject.id, subject);
      for (int i = 0; i < plan.length; i++) {
        final (String id, MatchStatus status) = plan[i];
        final Person other = _testPerson(
          id: 'ideas-other-$i',
          firstName: 'מועמדת',
          lastName: '$i',
          gender: Gender.female,
          age: 25,
          now: now,
        );
        await Hive.box<Person>('people').put(other.id, other);
        await Hive.box<MatchIdea>('matches').put(
          id,
          MatchIdea(
            id: id,
            personAId: subject.id,
            personBId: other.id,
            status: status,
            currentHandler: CurrentHandler.me,
            createdAt: now,
            // Newest first inside a shelf, so a later index is a later edit.
            updatedAt: now.add(Duration(minutes: i)),
          ),
        );
      }
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    AppRouter.router.go('/people/${subject.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The once-per-install rating prompt fires from the home screen behind
    // this one and would swallow every scroll. Nothing here is about it.
    if (find.text('לא עכשיו').evaluate().isNotEmpty) {
      await tester.tap(find.text('לא עכשיו'));
      await tester.pumpAndSettle();
    }

    final Finder scroller = find.byType(Scrollable).first;
    // **Every idea, not only the live ones.** The heading used to read
    // "הצעות פתוחות (3)" and a closed idea was invisible on the one page
    // where "have we already tried this?" is asked.
    await tester.scrollUntilVisible(
      find.text('רעיונות (7)'),
      250,
      scrollable: scroller,
    );
    await tester.pump(const Duration(milliseconds: 250));

    // Five rows, then the way to the rest.
    expect(find.text('עוד 2 רעיונות'), findsOneWidget);
    // פתוחות lead, and the newest of them leads those: open-c was edited
    // after open-b, which was edited after open-a.
    expect(find.text('מועמדת 5'), findsOneWidget);
    expect(find.text('מועמדת 4'), findsOneWidget);
    expect(find.text('מועמדת 2'), findsOneWidget);
    // Then בהמתנה — both of them, which is what fills the five.
    expect(find.text('מועמדת 6'), findsOneWidget);
    expect(find.text('מועמדת 1'), findsOneWidget);
    // And סגורות are the two behind the chevron.
    expect(find.text('מועמדת 0'), findsNothing);
    expect(find.text('מועמדת 3'), findsNothing);

    await tester.tap(find.text('עוד 2 רעיונות'));
    await tester.pumpAndSettle();
    expect(find.text('מועמדת 0'), findsWidgets);
    expect(find.text('הצגה מקוצרת'), findsOneWidget);

    // Filtering narrows to one shelf, and re-collapses with it.
    await tester.tap(find.text('סגורות'));
    await tester.pumpAndSettle();
    expect(find.text('מועמדת 5'), findsNothing);
    expect(find.text('מועמדת 0'), findsWidgets);
    expect(find.text('עוד 2 רעיונות'), findsNothing);
  });

  testWidgets('Tapping the profile photo opens the full card full screen', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 7, 27);
    // The number matters: the viewer's messaging action follows it. A mobile
    // number keeps the WhatsApp button this test looks for; without one the
    // bar would (correctly) show no chat action at all.
    final Person profile = Person(
      id: 'card-viewer-person',
      phone: '0501111111',
      firstName: 'הלל',
      lastName: 'אבולעפיה',
      gender: Gender.male,
      manualAge: 27,
      description: 'שורה ראשונה\nסוף הכרטיס המלא',
      createdAt: now,
      updatedAt: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(profile.id, profile);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    AppRouter.router.go('/people/${profile.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byType(PersonAvatar).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // The viewer carries both app-bar actions alongside the card itself. Both
    // are icons: over a photograph the share label was the one piece of chrome
    // wide enough to compete with the picture under it.
    expect(find.byType(PersonCardViewer), findsOneWidget);
    expect(find.textContaining('סוף הכרטיס המלא'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(PersonCardViewer),
        matching: find.text('שיתוף כרטיס'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(PersonCardViewer),
        matching: find.byTooltip('שיתוף כרטיס'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('פתיחת שיחה ב-WhatsApp'), findsOneWidget);

    await tester.tap(find.text('הכרטיס המלא'));
    await tester.pumpAndSettle();
    expect(find.text('הצג פחות'), findsOneWidget);

    await tester.tap(find.byTooltip('סגירה'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PersonCardViewer), findsNothing);
  });

  testWidgets('The home board is a few rows; the whole board is one tap away', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 8, 15);
    final Person friend = Person(
      id: 'board-add-person',
      firstName: 'נעמי',
      lastName: 'שגב',
      gender: Gender.female,
      manualAge: 24,
      createdAt: now,
      updatedAt: now,
    );
    await tester.runAsync(
      () => Hive.box<Person>('people').put(friend.id, friend),
    );

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // **The top of the page is the data**: "הנתונים שלי" | "נתוני הקהילה"
    // with its window switch, where the four squares used to be. The
    // action list is at the foot of the page.
    expect(find.byType(ActivityFigureRow), findsNothing);
    expect(find.byType(HomeWeekBlock), findsOneWidget);
    expect(find.text(HomeWeekBlock.myLabel), findsOneWidget);
    expect(find.text('מה עושים עכשיו?'), findsNothing);
    // No standing recommendation in the action area any more.
    expect(find.text('כל חבר שמצטרף למאגר הוא עוד סיכוי להתאמה'), findsNothing);
    // Under a hundred friends: the milestone, as one compact line between
    // the heading and the list — at the foot of the page now.
    await _scrollHomeTo(tester, find.text('1/10 חברים במאגר · עוד 9 ליעד הבא'));
    expect(
      tester.getCenter(find.text('הפעולה הבאה שלך')).dy,
      lessThan(
        tester.getCenter(find.text('1/10 חברים במאגר · עוד 9 ליעד הבא')).dy,
      ),
    );

    // The list of what to do next has no title and no shelves; with no work
    // waiting it carries the prompts (a photo, invitations, connections), and
    // the whole board is one tap away.
    expect(find.text('הלוח שלי'), findsNothing);
    await _showWholeActionList(tester);
    // Under it, one quiet line: the WhatsApp group and sharing the app.
    expect(find.text(HomeCommunityLink.compactShareLabel), findsOneWidget);
    expect(find.text('כרטיסים וגישה'), findsNothing);
    expect(find.textContaining('תמונת פרופיל'), findsOneWidget);
    expect(find.text('שדכנים מאנשי הקשר שלך'), findsOneWidget);
    expect(find.text('הוספה ללוח'), findsNothing);

    await tester.tap(find.text('לכל הלוח'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The whole board, with its shelves across the top. One friend and
    // nothing to do yet: an honest, short empty line rather than filler.
    expect(find.byType(BoardScreen), findsOneWidget);
    for (final String chip in <String>[
      'הכל',
      'כרטיסים וגישה',
      'התראות',
      'רעיונות פתוחים',
      'הצעות מהמאגר',
    ]) {
      expect(find.text(chip), findsOneWidget);
    }
    expect(find.text('הלוח ריק כרגע'), findsOneWidget);

    await tester.ensureVisible(find.text('הוספה ללוח'));
    await tester.pump();
    await tester.tap(find.text('הוספה ללוח'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Two lists, because a friend and a proposal are not comparable things to
    // put in front of somebody in one combined list. Scoped to the sheet's own
    // rows — "הוספת רעיון" is also one of the page's two entry tiles behind it.
    expect(find.widgetWithText(ListTile, 'הוספת חבר'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'הוספת רעיון'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'הוספת חבר'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('הוספת חבר ללוח'), findsOneWidget);

    await tester.tap(find.text('נעמי שגב').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    expect(
      HomeBoardStore.instance.contains(HomeItemKind.person, friend.id),
      isTrue,
    );
    addTearDown(
      () => HomeBoardStore.instance.remove(HomeItemKind.person, friend.id),
    );
  });

  testWidgets('Every open idea lands on the board, with its next step on it', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Fresh, so the line under it is the next step rather than "עבר זמן
    // בלי עדכון".
    final DateTime now = DateTime.now();
    final Person male = Person(
      id: 'board-open-male',
      firstName: 'דוד',
      lastName: 'כהן',
      gender: Gender.male,
      manualAge: 26,
      createdAt: now,
      updatedAt: now,
    );
    final Person female = Person(
      id: 'board-open-female',
      firstName: 'שרה',
      lastName: 'לוי',
      gender: Gender.female,
      manualAge: 24,
      createdAt: now,
      updatedAt: now,
    );
    final MatchIdea idea = MatchIdea(
      id: 'board-open-idea',
      personAId: male.id,
      personBId: female.id,
      status: MatchStatus.idea,
      currentHandler: CurrentHandler.me,
      createdAt: now,
      updatedAt: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(male.id, male);
      await Hive.box<Person>('people').put(female.id, female);
      await Hive.box<MatchIdea>('matches').put(idea.id, idea);
    });
    addTearDown(() async {
      await Hive.box<Person>('people').delete(male.id);
      await Hive.box<Person>('people').delete(female.id);
      await Hive.box<MatchIdea>('matches').delete(idea.id);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // **The row says who, then what**: "דוד ❤️ שרה", and under it a brand-new
    // proposal's step — the boy is asked first.
    const String action = 'דוד \u2665 שרה';
    await _scrollHomeTo(tester, _glyphText(action));
    expect(find.text('לשאול את דוד'), findsOneWidget);

    // Nobody pinned this proposal: it is on the list because it is open.
    expect(
      HomeBoardStore.instance.contains(HomeItemKind.idea, idea.id),
      isFalse,
    );
    expect(_glyphText(action), findsOneWidget);

    // **On the home screen it is a line of a chat-like list**: no frame and
    // no coloured bars — those stay on the whole board.
    expect(
      find.descendant(
        of: find.ancestor(of: _glyphText(action), matching: find.byType(Row)),
        matching: find.byType(AccentStripe),
      ),
      findsNothing,
    );

    // On the whole board, its own chip shows it; the database's suggestions
    // chip says it has nothing, in one short line.
    await _showWholeActionList(tester);
    await tester.tap(find.text('לכל הלוח'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('רעיונות פתוחים'));
    await tester.pump();
    expect(_glyphText('דוד \u2665 שרה'), findsOneWidget);
    // The chips scroll sideways on a narrow phone.
    await tester.ensureVisible(find.text('הצעות מהמאגר'));
    await tester.pump();
    await tester.tap(find.text('הצעות מהמאגר'));
    await tester.pump();
    expect(find.text('דוד & שרה'), findsNothing);
    expect(find.text('אין כרגע הצעות חדשות מהמאגר'), findsOneWidget);
    expect(find.text('הפעולות הבאות שלך'), findsNothing);
  });

  testWidgets('Cards and access: shared cards and cards to ask for', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime.now();
    final Person shared = Person(
      id: 'board-card-shared',
      firstName: 'יעל',
      lastName: 'ברק',
      gender: Gender.female,
      manualAge: 25,
      cardOwnerUid: 'owner-shared',
      createdAt: now,
      updatedAt: now,
    );
    final Person writer = Person(
      id: 'board-card-writer',
      firstName: 'אורי',
      lastName: 'נחום',
      gender: Gender.male,
      manualAge: 27,
      phone: '0521234567',
      createdAt: now,
      updatedAt: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(shared.id, shared);
      await Hive.box<Person>('people').put(writer.id, writer);
    });
    addTearDown(() async {
      await Hive.box<Person>('people').delete(shared.id);
      await Hive.box<Person>('people').delete(writer.id);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    tester
        .element(find.byType(HomeScreen))
        .read<InboxProvider>()
        .debugSetItems(<InboxItem>[
          InboxItem(
            id: 'notice-card-created',
            kind: 'cardCreated',
            title: 'אורי נחום הוסיף כרטיס אישי',
            body: 'אפשר לבקש גישה לפרטים',
            route: '/reminders',
            read: false,
            ownerUid: 'owner-writer',
            ownerPhoneHash: PhoneIdentity.hash('0521234567'),
            createdAt: now,
          ),
        ]);
    await tester.pump();

    await _showWholeActionList(tester);
    await tester.tap(find.text('לכל הלוח'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('כרטיסים וגישה'));
    await tester.pump();

    // A friend who shared their card, and one who wrote a card and has not —
    // with the one thing to do about it on the row itself.
    expect(find.text('יעל ברק'), findsOneWidget);
    expect(find.text('אורי נחום'), findsOneWidget);
    expect(find.text('בקשת גישה'), findsOneWidget);

    // A long press only opens the menu; "הסרה מהלוח שלי" is in it, and
    // takes the row off the board without touching the friend.
    await tester.longPress(find.text('יעל ברק'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('יעל ברק'), findsOneWidget);
    expect(find.text('הסרה מהלוח שלי'), findsOneWidget);
    await tester.tap(find.text('הסרה מהלוח שלי'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('יעל ברק'), findsNothing);
    expect(
      tester
          .element(find.byType(BoardScreen))
          .read<PersonRepository>()
          .getById(shared.id),
      isNotNull,
    );
    HomeBoardStore.instance.unhide('card:${shared.id}');
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('No bell: a notice is neither a bell nor an action row', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    // The board is drawn from the first friend on.
    final DateTime now = DateTime.now();
    final Person friend = Person(
      id: 'notice-friend',
      firstName: 'רון',
      lastName: 'כץ',
      gender: Gender.male,
      manualAge: 26,
      createdAt: now,
      updatedAt: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(friend.id, friend);
    });
    addTearDown(() async {
      await Hive.box<Person>('people').delete(friend.id);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final InboxProvider inbox = tester
        .element(find.byType(HomeScreen))
        .read<InboxProvider>();
    inbox.debugSetItems(<InboxItem>[
      InboxItem(
        id: 'notice-declined',
        kind: 'accessDeclined',
        title: 'דני לוי לא אישר גישה',
        body: '',
        route: '/reminders',
        read: false,
        ownerUid: 'owner-declined',
        createdAt: DateTime.now(),
      ),
    ]);
    await tester.pump();

    // There is no bell and no notifications page any more (2026-11-29); a
    // notice is not one of "הפעולה הבאה שלך" either — it belongs to the
    // places it is about and to "מה חדש אצלי".
    expect(find.byTooltip('התראות'), findsNothing);
    expect(find.text('דני לוי לא אישר גישה'), findsNothing);
    expect(inbox.unreadCount, 1);
    AppRouter.router.go('/reminders');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('Pinning a person opens the board with them on it', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 8, 2);
    final Person profile = Person(
      id: 'board-navigation-person',
      firstName: 'אבישי',
      lastName: 'הלוי',
      gender: Gender.male,
      manualAge: 29,
      createdAt: now,
      updatedAt: now,
    );
    HomeBoardStore.instance.remove(HomeItemKind.person, profile.id);
    addTearDown(
      () => HomeBoardStore.instance.remove(HomeItemKind.person, profile.id),
    );
    await tester.runAsync(
      () => Hive.box<Person>('people').put(profile.id, profile),
    );

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    AppRouter.router.go('/people/${profile.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('הוספה ללוח שלי'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 500));

    // A pin opens the whole board, where pins live — the home screen's list
    // is "הפעולה הבאה שלך", and a pin is not an action by itself.
    expect(find.byType(BoardScreen), findsOneWidget);
    expect(find.text('אבישי הלוי'), findsWidgets);
  });

  testWidgets('A friend in "חברים שהוספת" opens their profile, not a blank', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    await tester.runAsync(
      () => Hive.box<Person>('people').put(
        'stats-friend',
        _testPerson(
          id: 'stats-friend',
          firstName: 'תמר',
          lastName: 'גולן',
          gender: Gender.female,
          age: 25,
          now: now,
        ),
      ),
    );
    addTearDown(() => Hive.box<Person>('people').delete('stats-friend'));

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/home');
    await tester.pump();
    // The list is a page above the tabs; `/people/:id` is inside them. Pushed
    // from here the old way, go_router could not build the profile at all.
    AppRouter.router.push('/stats/month/people?window=all');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('תמר גולן').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(tester.takeException(), isNull);
    expect(find.byType(PersonDetailScreen), findsOneWidget);
  });

  testWidgets('The edit route opens the card editor over the profile', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2026, 8, 2);
    final Person profile = Person(
      id: 'quick-edit-route-person',
      firstName: 'אבישי',
      lastName: 'כהן',
      gender: Gender.male,
      manualAge: 29,
      religiousLevel: ReligiousLevel.datiLeumi,
      createdAt: now,
      updatedAt: now,
    );
    await tester.runAsync(
      () => Hive.box<Person>('people').put(profile.id, profile),
    );

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/people/${profile.id}/edit');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('עריכת כרטיס'), findsOneWidget);
    expect(find.text('שם פרטי'), findsOneWidget);
    Navigator.of(tester.element(find.text('עריכת כרטיס'))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(PersonDetailScreen), findsOneWidget);
  });

  testWidgets('A link to one proposal lands on the list, with it on top', (
    WidgetTester tester,
  ) async {
    // There is no proposal screen any more. `/matches/:id` is still a route,
    // because a dozen places point at it — a notification, a reminder row, a
    // home card — and it now renders the list with that proposal lifted to the
    // front, carrying everything the page used to.
    final DateTime now = DateTime(2026, 7, 27);
    final Person male = _testPerson(
      id: 'detail-male',
      firstName: 'הלל',
      lastName: 'אבולעפיה',
      gender: Gender.male,
      age: 27,
      now: now,
      city: 'ירושלים',
    );
    final Person female = _testPerson(
      id: 'detail-female',
      firstName: 'כרמל',
      lastName: 'לוי',
      gender: Gender.female,
      age: 25,
      now: now,
    );
    final MatchIdea match = _testMatch(
      id: 'detail-match',
      personAId: male.id,
      personBId: female.id,
      now: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(male.id, male);
      await Hive.box<Person>('people').put(female.id, female);
      await Hive.box<MatchIdea>('matches').put(match.id, match);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches/${match.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('הלל אבולעפיה'), findsOneWidget);
    expect(find.text('כרמל לוי'), findsOneWidget);
    // The status is on the card itself, as the stage a matchmaker reads.
    expect(find.text('סטטוס: רעיון חדש', findRichText: true), findsOneWidget);
    // A candidate's city is not part of the proposal card.
    expect(find.textContaining('ירושלים'), findsNothing);

    // Everything the proposal screen offered is behind one folded line.
    expect(find.text('פעולות'), findsOneWidget);
    await tester.tap(find.text('פעולות'));
    await tester.pumpAndSettle();

    // The promotion leads the panel: the same fixed heading and question on
    // every open idea, with a button per side.
    expect(find.text('יאללה לקדם'), findsOneWidget);
    // Then, in the same box, the next reminder and the go-between. The
    // status moves are not repeated here: they live on the card's status.
    expect(find.text('העברה להמתנה'), findsNothing);
    expect(find.text('הוספת איש קשר שקשור להצעה'), findsOneWidget);
    // The journal is not a seventh button — opening the panel is what opens
    // the journal.
    expect(find.text('יומן הרעיון'), findsOneWidget);

    // Each side's availability is still changeable in place.
    await tester.tap(find.text('פנוי').first);
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('תפוס'), findsOneWidget);
    expect(find.text('בהפסקה'), findsOneWidget);
  });

  testWidgets(
    'A due reminder lifts its idea with its reason until it is opened',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      IdeaAttention.resetForTest();
      addTearDown(() async {
        await Hive.box<dynamic>('settings').delete(IdeaAttention.handledKey);
        await Hive.box<dynamic>('settings').delete(IdeaAttention.seenKey);
        IdeaAttention.resetForTest();
      });
      final DateTime now = DateTime.now();
      final DateTime due = DateTime(now.year, now.month, now.day);
      final List<Person> people = <Person>[
        _testPerson(
          id: 'lift-a',
          firstName: 'מורם',
          lastName: 'אחד',
          gender: Gender.male,
          age: 27,
          now: now,
        ),
        _testPerson(
          id: 'lift-b',
          firstName: 'מורמת',
          lastName: 'אחת',
          gender: Gender.female,
          age: 25,
          now: now,
        ),
        _testPerson(
          id: 'plain-a',
          firstName: 'רגיל',
          lastName: 'אחד',
          gender: Gender.male,
          age: 28,
          now: now,
        ),
        _testPerson(
          id: 'plain-b',
          firstName: 'רגילה',
          lastName: 'אחת',
          gender: Gender.female,
          age: 26,
          now: now,
        ),
      ];
      await tester.runAsync(() async {
        await Hive.box<Person>('people').putAll(<String, Person>{
          for (final Person person in people) person.id: person,
        });
        await Hive.box<MatchIdea>('matches').putAll(<String, MatchIdea>{
          'lifted': _testMatch(
            id: 'lifted',
            personAId: 'lift-a',
            personBId: 'lift-b',
            now: now.subtract(const Duration(days: 10)),
            reminderDate: due,
          ),
          'plain': _testMatch(
            id: 'plain',
            personAId: 'plain-a',
            personBId: 'plain-b',
            now: now,
          ),
        });
      });

      await tester.pumpWidget(_buildTestApp());
      await tester.pump();
      AppRouter.router.go('/matches');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('רעיון אחד מחכה לך'), findsOneWidget);
      // Why it is up here, in words — never "reminder triggered".
      expect(find.text('הגיע הזמן לבדוק מה קורה'), findsOneWidget);
      // Lifted above the newer idea, which would otherwise lead.
      expect(
        tester.getTopLeft(find.text('מורם אחד')).dy,
        lessThan(tester.getTopLeft(find.text('רגיל אחד')).dy),
      );
      // Entering the page took the tab's dot away; the idea stays lifted.
      await tester.pump(const Duration(milliseconds: 100));
      expect(IdeaAttention.sectionSeenAt, isNotNull);
      expect(
        IdeaAttention.tabDot(
          IdeaAttention.of(
            tester.element(find.byType(ShellBottomBar)).read<MatchRepository>(),
          ),
        ),
        isFalse,
      );

      // Opened (here: on another phone of the account) — back in its place.
      IdeaAttention.markOpened(
        'lifted',
        'idea_recheck:lifted:${due.millisecondsSinceEpoch}',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('רעיון אחד מחכה לך'), findsNothing);
      expect(
        tester.getTopLeft(find.text('מורם אחד')).dy,
        greaterThan(tester.getTopLeft(find.text('רגיל אחד')).dy),
      );
    },
  );

  testWidgets('Ideas default to all live states and celebrate dating couples', (
    WidgetTester tester,
  ) async {
    // Room for the four live cards. Every card carries a status band of its own
    // now, so three of them no longer fit in the 600 points the default test
    // surface has — and the width is kept generous so the names stay whole
    // rather than falling back to first names, which is what this asserts on.
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 8, 2);
    final List<Person> people = <Person>[
      _testPerson(
        id: 'all-open-a',
        firstName: 'פתוח',
        lastName: 'אחד',
        gender: Gender.male,
        age: 27,
        now: now,
      ),
      _testPerson(
        id: 'all-open-b',
        firstName: 'פתוחה',
        lastName: 'אחת',
        gender: Gender.female,
        age: 25,
        now: now,
      ),
      _testPerson(
        id: 'all-wait-a',
        firstName: 'ממתין',
        lastName: 'אחד',
        gender: Gender.male,
        age: 28,
        now: now,
      ),
      _testPerson(
        id: 'all-wait-b',
        firstName: 'ממתינה',
        lastName: 'אחת',
        gender: Gender.female,
        age: 26,
        now: now,
      ),
      _testPerson(
        id: 'all-date-a',
        firstName: 'שמח',
        lastName: 'חתן',
        gender: Gender.male,
        age: 29,
        now: now,
      ),
      _testPerson(
        id: 'all-date-b',
        firstName: 'שמחה',
        lastName: 'כלה',
        gender: Gender.female,
        age: 27,
        now: now,
      ),
      _testPerson(
        id: 'all-archive-a',
        firstName: 'ארכיון',
        lastName: 'אחד',
        gender: Gender.male,
        age: 30,
        now: now,
      ),
      _testPerson(
        id: 'all-archive-b',
        firstName: 'ארכיון',
        lastName: 'שתיים',
        gender: Gender.female,
        age: 28,
        now: now,
      ),
    ];
    final List<MatchIdea> matches = <MatchIdea>[
      _testMatch(
        id: 'all-open',
        personAId: 'all-open-a',
        personBId: 'all-open-b',
        now: now,
      ),
      _testMatch(
        id: 'all-wait',
        personAId: 'all-wait-a',
        personBId: 'all-wait-b',
        now: now,
      )..status = MatchStatus.unavailable,
      _testMatch(
        id: 'all-dating',
        personAId: 'all-date-a',
        personBId: 'all-date-b',
        now: now,
      )..status = MatchStatus.dating,
      _testMatch(
        id: 'all-archive',
        personAId: 'all-archive-a',
        personBId: 'all-archive-b',
        now: now,
      )..status = MatchStatus.rejected,
    ];
    await tester.runAsync(() async {
      await Hive.box<Person>('people').putAll(<String, Person>{
        for (final Person person in people) person.id: person,
      });
      await Hive.box<MatchIdea>('matches').putAll(<String, MatchIdea>{
        for (final MatchIdea match in matches) match.id: match,
      });
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // All five categories are buttons on one row — none of them off the edge
    // behind a scroll that gives no sign it can be scrolled.
    expect(find.text('הכל'), findsOneWidget);
    expect(find.text('פתוחים'), findsOneWidget);
    expect(find.text('בהמתנה'), findsWidgets); // the button, and the card
    expect(find.text('נסגרו'), findsOneWidget);
    // The name and the age are two spans now, so the age can hold its ground
    // while a long name gives way — see match_idea_card_test.dart.
    expect(find.text('פתוח אחד'), findsOneWidget);
    expect(find.text('ממתין אחד'), findsOneWidget);
    // Every live card says where its proposal stands, as one line at its
    // foot — "סטטוס: יוצאים" — beside the category button's own word.
    expect(find.text('יוצאים'), findsOneWidget);
    expect(find.text('סטטוס: יוצאים', findRichText: true), findsOneWidget);
    expect(find.text('ארכיון אחד'), findsNothing);

    // Tapping a proposal compares the two candidates rather than opening a
    // page of its own.
    await tester.tap(find.text('פתוח אחד'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('השוואת כרטיסים'), findsOneWidget);
  });

  testWidgets(
    'the couples strip is on the board and the category counts stay pinned',
    (WidgetTester tester) async {
      // Deliberately short, so a handful of cards is more than one screenful.
      await tester.binding.setSurfaceSize(const Size(390, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final DateTime now = DateTime(2026, 8, 2);
      final List<Person> people = <Person>[
        for (int i = 0; i < 8; i++)
          _testPerson(
            id: 'scroll-$i',
            firstName: 'מועמד$i',
            lastName: 'לבדיקה',
            gender: i.isEven ? Gender.male : Gender.female,
            age: 25 + i,
            now: now,
          ),
      ];
      final List<MatchIdea> matches = <MatchIdea>[
        for (int i = 0; i < 4; i++)
          _testMatch(
            id: 'scroll-match-$i',
            personAId: 'scroll-${i * 2}',
            personBId: 'scroll-${i * 2 + 1}',
            now: now,
          ),
      ];
      // One couple who are out, which is what puts the banner on the page.
      matches.first.status = MatchStatus.dating;

      await tester.runAsync(() async {
        await Hive.box<Person>('people').putAll(<String, Person>{
          for (final Person person in people) person.id: person,
        });
        await Hive.box<MatchIdea>('matches').putAll(<String, MatchIdea>{
          for (final MatchIdea match in matches) match.id: match,
        });
      });

      await tester.pumpWidget(_buildTestApp());
      await tester.pump();
      AppRouter.router.go('/matches');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // **The couples who are out are celebrated on הלוח שלי, not here.** The
      // ideas page opens straight onto its counts.
      expect(find.byType(DatingCouplesStrip), findsNothing);
      expect(find.text('פתוחים'), findsOneWidget);
      final double countsTop = tester.getTopLeft(find.text('פתוחים')).dy;

      // The counts are pinned: scrolling moves the list and not them.
      final ScrollableState list = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        ),
      );
      list.position.jumpTo(600);
      await tester.pumpAndSettle();
      expect(find.text('פתוחים'), findsOneWidget);
      expect(tester.getTopLeft(find.text('פתוחים')).dy, closeTo(countsTop, 1));

      // And the strip is on the whole board ("לכל הלוח"); the home screen
      // keeps only the board's first few rows.
      AppRouter.router.go('/home');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(DatingCouplesStrip), findsNothing);
      AppRouter.router.push('/board');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(DatingCouplesStrip), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('the ideas banner is the app wordmark, and folds away for an '
      'open proposal', (WidgetTester tester) async {
    // Deliberately short: the point of the test is that the list scrolls under
    // a header that is allowed to leave.
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 8, 2);
    final Person male = _testPerson(
      id: 'fold-male',
      firstName: 'אביחי',
      lastName: 'כהן',
      gender: Gender.male,
      age: 27,
      now: now,
    );
    final Person female = _testPerson(
      id: 'fold-female',
      firstName: 'תמר',
      lastName: 'לוי',
      gender: Gender.female,
      age: 25,
      now: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>(
        'people',
      ).putAll(<String, Person>{male.id: male, female.id: female});
      await Hive.box<MatchIdea>('matches').put(
        'fold-match',
        _testMatch(
          id: 'fold-match',
          personAId: male.id,
          personBId: female.id,
          now: now,
        ),
      );
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The banner carries the page's own name now, not the wordmark: only בית
    // has no name of its own, so only בית signs itself. The tab at the foot
    // is the short "רעיונות".
    expect(find.byType(ShadchanWordmark), findsNothing);
    expect(find.text('הרעיונות שלי'), findsOneWidget);
    expect(find.text('רעיונות'), findsOneWidget);
    // And the search row is part of the bar, so it never folds away.
    expect(find.byType(ShadchanSearchBottom), findsOneWidget);

    // Switching category rebuilds the list under the same scroll controller.
    // Doing it in both directions is what would catch a controller left
    // attached to two positions at once.
    await tester.tap(find.text('פתוחים'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('נסגרו'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('הכל'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // With everything closed the header stays put however far the list is
    // scrolled: it is the map of a list being scanned.
    await tester.drag(find.byType(MatchIdeaCard).first, const Offset(0, -220));
    await tester.pumpAndSettle();
    expect(find.text('פתוחים'), findsOneWidget);

    // Open a proposal's actions and scroll: the category row stays pinned under
    // the search field. It is one compact line and the only way between the
    // shelves, so it no longer folds away for an open panel.
    await tester.tap(find.text('פעולות'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(MatchIdeaCard).first, const Offset(0, -220));
    await tester.pumpAndSettle();
    expect(find.text('פתוחים'), findsOneWidget);
    expect(find.text('הרעיונות שלי'), findsOneWidget);
    expect(find.byType(ShadchanSearchBottom), findsOneWidget);

    await tester.ensureVisible(find.text('סגירת פעולות'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('סגירת פעולות'));
    await tester.pumpAndSettle();
    expect(find.text('פתוחים'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('New ideas uses the matching explanation and rejection wording', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2026, 8, 2);
    final Person male = _testPerson(
      id: 'new-idea-man',
      firstName: 'אורי',
      lastName: 'כהן',
      gender: Gender.male,
      age: 27,
      now: now,
    )..religiousLevel = ReligiousLevel.datiLeumi;
    final Person female = _testPerson(
      id: 'new-idea-woman',
      firstName: 'נועה',
      lastName: 'לוי',
      gender: Gender.female,
      age: 25,
      now: now,
    )..religiousLevel = ReligiousLevel.datiLeumi;
    await tester.runAsync(() async {
      await Hive.box<Person>(
        'people',
      ).putAll(<String, Person>{male.id: male, female.id: female});
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/ideas/new');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The same shape "עוצרים רגע לחשוב על החברים" opens with — one warm line
    // on bare paper, not a tinted banner explaining the matching rules.
    expect(find.text('כמה זוגות מהמאגר שאולי דווקא מתאימים!'), findsOneWidget);
    expect(find.text('לא מתאים'), findsOneWidget);
    expect(find.text('לא עכשיו'), findsNothing);
  });

  testWidgets('Profile-canvas app bars keep a dark title, not cream on cream', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final DateTime now = DateTime(2026, 7, 27);
    final Person person = _testPerson(
      id: 'title-person',
      firstName: 'הלל',
      lastName: 'אבולעפיה',
      gender: Gender.male,
      age: 27,
      now: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(person.id, person);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/people/${person.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('התאמות'));
    await tester.pumpAndSettle();

    final RenderParagraph title = tester.renderObject<RenderParagraph>(
      find.text('התאמות · הלל אבולעפיה'),
    );
    final Color? color = title.text.style?.color;
    expect(color, isNotNull);
    // Dark ink on the cream bar — the banner's cream text would be invisible.
    expect(color!.computeLuminance(), lessThan(0.3));
  });

  testWidgets(
    'returning from a new idea and WhatsApp preserves the suggestion position',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final now = DateTime(2026, 7, 27);
      final source = _testPerson(
        phone: '0501234567',
        description: 'כרטיס דוד',
        id: 'source-stable',
        firstName: 'דוד',
        lastName: 'לוי',
        gender: Gender.male,
        age: 27,
        now: now,
      );
      final candidates = List.generate(
        15,
        (i) => _testPerson(
          id: 'stable-$i',
          firstName: 'חברה$i',
          lastName: 'כהן',
          gender: Gender.female,
          age: 25,
          now: now.subtract(Duration(minutes: i)),
          phone: '0509876543',
          description: 'כרטיס אישי',
        ),
      );
      await tester.runAsync(() async {
        await Hive.box<Person>('people').put(source.id, source);
        for (final person in candidates) {
          await Hive.box<Person>('people').put(person.id, person);
        }
      });
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      final root = tester.element(find.byType(HomeScreen));
      openSuggestionsFor(root, source.id);
      await tester.pumpAndSettle();
      final scroll = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last;
      await tester.scrollUntilVisible(
        find.text('חברה8 כהן'),
        300,
        scrollable: scroll,
      );
      await tester.pumpAndSettle();
      final position = tester.state<ScrollableState>(scroll).position;
      final offset = position.pixels;
      final beforeY = tester
          .getTopLeft(find.byKey(const ValueKey<String>('stable-8')))
          .dy;
      final repository = root.read<MatchRepository>();
      final idea = await tester.runAsync(
        () => repository.create(source.id, candidates[8].id),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('stable-8'))).dy,
        closeTo(beforeY, 1),
      );
      await tester.tap(find.text('חברה8 כהן'));
      await tester.pumpAndSettle();
      expect(idea, isNotNull);
      await tester.tap(find.byType(FaIcon).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('פתיחת שיחה עם'), findsOneWidget);
      Navigator.of(tester.element(find.textContaining('פתיחת שיחה עם'))).pop();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('התאמות · דוד לוי'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey<String>('stable-8')),
          matching: find.text('לרעיון הקיים'),
        ),
        findsOneWidget,
      );
      expect(position.pixels, closeTo(offset, 1));
      expect(
        tester.getTopLeft(find.byKey(const ValueKey<String>('stable-8'))).dy,
        closeTo(beforeY, 1),
      );
    },
  );

  testWidgets(
    'a match row opens the full card, and an empty card asks for details',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final DateTime now = DateTime(2026, 7, 27);
      final Person source = _testPerson(
        id: 'row-source',
        firstName: 'אביב',
        lastName: 'כהן',
        gender: Gender.male,
        age: 27,
        now: now,
      );
      final Person bare = _testPerson(
        id: 'row-bare',
        firstName: 'תמר',
        lastName: 'ריקה',
        gender: Gender.female,
        age: 25,
        now: now,
        phone: '0521234567',
      );
      await tester.runAsync(() async {
        await Hive.box<Person>(
          'people',
        ).putAll(<String, Person>{source.id: source, bare.id: bare});
      });
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      openSuggestionsFor(tester.element(find.byType(HomeScreen)), source.id);
      await tester.pumpAndSettle();

      final Finder row = find.byKey(const ValueKey<String>('row-bare'));
      expect(
        find.descendant(of: row, matching: find.text('פתיחת רעיון')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('לא מתאים')),
        findsOneWidget,
      );
      // The two answers in the app's own glyphs, beside the person.
      expect(
        find.descendant(of: row, matching: find.byType(IdeaAction)),
        findsNWidgets(2),
      );

      await tester.tap(
        find.descendant(of: row, matching: find.byTooltip('פתיחת הכרטיס')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PersonCardViewer), findsOneWidget);
      expect(find.text('עדיין אין כרטיס מלא לתמר'), findsOneWidget);
      expect(find.text('בקשת פרטים ב־WhatsApp'), findsOneWidget);
    },
  );

  testWidgets(
    'התאמות rises as a sheet, frames a live idea and switches to squares',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final DateTime now = DateTime(2026, 7, 27);
      final Person source = _testPerson(
        id: 'sheet-source',
        firstName: 'אביב',
        lastName: 'כהן',
        gender: Gender.male,
        age: 27,
        now: now,
      );
      final Person withIdea = _testPerson(
        id: 'sheet-idea',
        firstName: 'נועה',
        lastName: 'לוי',
        gender: Gender.female,
        age: 25,
        now: now,
      );
      final Person plain = _testPerson(
        id: 'sheet-plain',
        firstName: 'תמר',
        lastName: 'רז',
        gender: Gender.female,
        age: 25,
        now: now,
      );
      final MatchIdea idea = _testMatch(
        id: 'sheet-match',
        personAId: source.id,
        personBId: withIdea.id,
        now: now,
      );
      await tester.runAsync(() async {
        await Hive.box<Person>('people').putAll(<String, Person>{
          source.id: source,
          withIdea.id: withIdea,
          plain.id: plain,
        });
        await Hive.box<MatchIdea>('matches').put(idea.id, idea);
      });
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      openSuggestionsFor(tester.element(find.byType(HomeScreen)), source.id);
      await tester.pumpAndSettle();

      // A sheet from the bottom, over the page it came from — not a new page.
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('התאמות · אביב כהן'), findsOneWidget);

      // The candidate with an open idea leads, framed in the open blue, and
      // is answered with a question mark; the plain one keeps its bulb.
      final Finder ideaRow = find.byKey(const ValueKey<String>('sheet-idea'));
      final Finder plainRow = find.byKey(const ValueKey<String>('sheet-plain'));
      expect(
        tester.getTopLeft(ideaRow).dy,
        lessThan(tester.getTopLeft(plainRow).dy),
      );
      expect(
        tester
            .widget<SuggestionRow>(
              find.descendant(
                of: ideaRow,
                matching: find.byType(SuggestionRow),
              ),
            )
            .frameColor,
        AppColors.primaryDark,
      );
      expect(
        find.descendant(of: ideaRow, matching: find.byIcon(AppIcons.help)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: plainRow, matching: find.byType(IdeaBulbIcon)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<SuggestionRow>(
              find.descendant(
                of: plainRow,
                matching: find.byType(SuggestionRow),
              ),
            )
            .frameColor,
        isNull,
      );

      // The sheet can be taken to the whole screen and back.
      final double openHeight = tester.getSize(find.byType(BottomSheet)).height;
      await tester.tap(find.byTooltip('מסך מלא'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(BottomSheet)).height,
        greaterThan(openHeight),
      );
      await tester.tap(find.byTooltip('הקטנת המסך'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(BottomSheet)).height,
        closeTo(openHeight, 1),
      );

      // Squares: the same people, the same answers, the same frame.
      await tester.tap(find.byTooltip('תצוגת ריבועים'));
      await tester.pumpAndSettle();
      expect(find.byType(SuggestionRow), findsNothing);
      expect(find.byType(SuggestionTile), findsNWidgets(2));
      expect(
        tester
            .widget<SuggestionTile>(
              find.descendant(
                of: find.byKey(const ValueKey<String>('sheet-idea')),
                matching: find.byType(SuggestionTile),
              ),
            )
            .frameColor,
        AppColors.primaryDark,
      );
      for (final String word in <String>['לרעיון הקיים', 'פתיחת רעיון']) {
        expect(find.text(word), findsOneWidget);
      }
      expect(find.text('לא מתאים'), findsNWidgets(2));
      expect(find.byTooltip('פתיחת הכרטיס'), findsNWidgets(2));
      // Remembered for the next visit (written outside the test's zone).
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(Hive.box<dynamic>('settings').get('suggestions.grid'), 'true');

      await tester.tap(find.byTooltip('תצוגת רשימה'));
      await tester.pumpAndSettle();
      expect(find.byType(SuggestionRow), findsNWidgets(2));
    },
  );

  testWidgets(
    'the התאמות filter offers "חזרה לסינון המקורי" instead of "נקה"',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final DateTime now = DateTime(2026, 7, 27);
      final Person source = _testPerson(
        id: 'reset-source',
        firstName: 'אביב',
        lastName: 'כהן',
        gender: Gender.male,
        age: 27,
        now: now,
      );
      await tester.runAsync(() async {
        await Hive.box<Person>('people').put(source.id, source);
        await MatchProposalFilterSheet.saveFiltersFor(
          source.id,
          const MatchProposalFilters(minAge: 20, maxAge: 22),
        );
      });
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      openSuggestionsFor(tester.element(find.byType(HomeScreen)), source.id);
      await tester.pumpAndSettle();

      // The sheet's own filter icon, over the page underneath.
      await tester.tap(find.byTooltip('סינון').last);
      await tester.pumpAndSettle();
      expect(find.text('נקה'), findsNothing);
      expect(find.text('חזרה לסינון המקורי'), findsOneWidget);

      await tester.tap(find.text('חזרה לסינון המקורי'));
      await tester.pumpAndSettle();
      // The saved filter is forgotten: the list is back on its own start.
      expect(MatchProposalFilterSheet.savedFiltersFor(source.id), isNull);
      expect(find.text('חזרה לסינון המקורי'), findsNothing);
    },
  );

  testWidgets('the settings carry the one name and the automatic filter', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/profile/settings');
    await tester.pumpAndSettle();

    expect(find.text('השם שלי'), findsOneWidget);
    expect(find.text('סינון אוטומטי בהתאמות'), findsOneWidget);

    await tester.tap(find.text('סינון אוטומטי בהתאמות'));
    await tester.pumpAndSettle();
    expect(find.text('הפרש גילים'), findsOneWidget);
    expect(find.text('בחור עד גיל 30'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('חזרה לברירת המחדל'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('חזרה לברירת המחדל'), findsOneWidget);
  });

  testWidgets('Each side of a proposal offers its chat or the other card', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 7, 27);
    final Person male = _testPerson(
      id: 'pair-wa-male',
      firstName: 'נדיב',
      lastName: 'לוי',
      gender: Gender.male,
      age: 27,
      now: now,
      phone: '0501234567',
      description: 'כרטיס של נדיב',
    );
    final Person female = _testPerson(
      id: 'pair-wa-female',
      firstName: 'נהרה',
      lastName: 'כהן',
      gender: Gender.female,
      age: 25,
      now: now,
      phone: '0509876543',
      description: 'כרטיס של נהרה',
    );
    final MatchIdea match = _testMatch(
      id: 'pair-wa-match',
      personAId: male.id,
      personBId: female.id,
      now: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(male.id, male);
      await Hive.box<Person>('people').put(female.id, female);
      await Hive.box<MatchIdea>('matches').put(match.id, match);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches/${match.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // One WhatsApp glyph per side, on that side's own face.
    expect(find.byType(FaIcon), findsNWidgets(2));
    // In RTL the first child sits on the right, and that side is the woman's.
    await tester.tap(find.byType(FaIcon).first);
    await tester.pumpAndSettle();

    expect(find.text('פתיחת שיחה עם נהרה'), findsOneWidget);
    expect(find.text('שליחת הכרטיס של נדיב אל נהרה'), findsOneWidget);
    // A card is its photos as much as its words, and the line says so.
    expect(find.text('הטקסט וכל התמונות של הכרטיס'), findsOneWidget);
  });

  testWidgets('"יאללה לקדם" asks about both sides, one button each', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 7, 27);
    final Person male = _testPerson(
      id: 'promote-male',
      firstName: 'נדיב',
      lastName: 'לוי',
      gender: Gender.male,
      age: 27,
      now: now,
      phone: '0501234567',
      description: 'כרטיס של נדיב',
    );
    final Person female = _testPerson(
      id: 'promote-female',
      firstName: 'נהרה',
      lastName: 'כהן',
      gender: Gender.female,
      age: 25,
      now: now,
      phone: '0509876543',
      description: 'כרטיס של נהרה',
    );
    final MatchIdea match = _testMatch(
      id: 'promote-match',
      personAId: male.id,
      personBId: female.id,
      now: now,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(male.id, male);
      await Hive.box<Person>('people').put(female.id, female);
      await Hive.box<MatchIdea>('matches').put(match.id, match);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches/${match.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('פעולות'));
    await tester.pumpAndSettle();

    // **No sheet.** The panel used to open one asking who to message and with
    // whose card, on a proposal nobody had been told about — a question with
    // one sensible answer, asked every single time because nothing was written
    // down about who already knew. The button names the side itself now.
    // A fixed panel now: the heading, the question, and a WhatsApp button
    // for each side — the stage moves behind the scenes when one is used.
    expect(find.text('יאללה לקדם'), findsOneWidget);
    expect(find.text('את מי תרצה לשאול על הרעיון?'), findsOneWidget);
    expect(find.text('פתיחת שיחה עם נהרה'), findsNothing);

    // The status is one small control, on the card itself.
    expect(find.text('סטטוס: רעיון חדש', findRichText: true), findsOneWidget);
  });

  testWidgets('The journal is a chat that writes itself, and stays editable', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final DateTime now = DateTime(2026, 7, 27);
    final Person male = _testPerson(
      id: 'note-male',
      firstName: 'הלל',
      lastName: 'אבולעפיה',
      gender: Gender.male,
      age: 27,
      now: now,
    );
    final Person female = _testPerson(
      id: 'note-female',
      firstName: 'כרמל',
      lastName: 'לוי',
      gender: Gender.female,
      age: 25,
      now: now,
    );
    final MatchIdea match = _testMatch(
      id: 'note-match',
      personAId: male.id,
      personBId: female.id,
      now: now,
    );
    final MatchNote written = MatchNote(
      id: 'note-1',
      matchId: match.id,
      text: 'דיברנו בטלפון',
      createdAt: now,
      isAutomatic: false,
    );
    // What the app files by itself. Every action on a proposal writes one of
    // these, so the journal answers "where does this stand?" without anybody
    // having to have kept notes.
    final MatchNote recorded = MatchNote(
      id: 'note-2',
      matchId: match.id,
      text: 'ההצעה עברה להמתנה',
      createdAt: now.add(const Duration(hours: 1)),
      isAutomatic: true,
    );
    await tester.runAsync(() async {
      await Hive.box<Person>('people').put(male.id, male);
      await Hive.box<Person>('people').put(female.id, female);
      await Hive.box<MatchIdea>('matches').put(match.id, match);
      await Hive.box<MatchNote>('match_notes').put(written.id, written);
      await Hive.box<MatchNote>('match_notes').put(recorded.id, recorded);
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches/${match.id}');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Opening the actions is all it takes: the journal is lying open at the
    // bottom of the panel, with everything that has happened in it. Each entry
    // is one rich line — the sentence, then the time in small type — so the
    // finder has to look inside it.
    await tester.tap(find.text('פעולות'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('דיברנו בטלפון', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('ההצעה עברה להמתנה', findRichText: true),
      findsOneWidget,
    );
    // A composer, because the journal is a conversation and not a log.
    expect(find.text('מה קרה עם הרעיון?'), findsOneWidget);

    // **Newest first**, and the automatic line is the newer of the two.
    final Offset written1 = tester.getTopLeft(
      find.textContaining('דיברנו בטלפון', findRichText: true),
    );
    final Offset recorded1 = tester.getTopLeft(
      find.textContaining('ההצעה עברה להמתנה', findRichText: true),
    );
    expect(recorded1.dy, lessThan(written1.dy));

    // A tap anywhere on the compact journal opens the full one — the "מסך מלא"
    // link in its corner is gone. Editing a line lives there.
    await tester.tap(find.textContaining('דיברנו בטלפון', findRichText: true));
    await tester.pumpAndSettle();
    expect(find.text('יומן הרעיון'), findsWidgets);

    // Every line is the matchmaker's to reword or remove — the automatic ones
    // included. The app only starts the sentences.
    await tester.tap(
      find.textContaining('דיברנו בטלפון', findRichText: true).last,
    );
    await tester.pumpAndSettle();

    expect(find.text('שורה ביומן'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'מחיקה'), findsOneWidget);
    final Finder dialogField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<TextField>(dialogField).controller?.text,
      written.text,
    );

    await tester.tap(find.widgetWithText(TextButton, 'ביטול'));
    await tester.pumpAndSettle();
    expect(find.text('שורה ביומן'), findsNothing);
    expect(
      Hive.box<MatchNote>('match_notes').get(written.id)?.text,
      written.text,
    );
  });

  testWidgets('Closing the details-message dialog does not break the overlay', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) {
            return TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const DetailsMessageDialog(
                  initialMessage: 'הודעת בדיקה',
                  showReset: false,
                ),
              ),
              child: const Text('פתיחה'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('פתיחה'));
    await tester.pumpAndSettle();
    expect(find.text('עריכת נוסח ההודעה'), findsOneWidget);

    await tester.tap(find.text('ביטול'));
    await tester.pumpAndSettle();

    expect(find.text('עריכת נוסח ההודעה'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelling quick contact details leaves the draft unchanged', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime.now();
    final Person draft = Person(
      id: 'pending-contact',
      firstName: 'רחל',
      lastName: 'כהן',
      gender: Gender.unknown,
      phone: '0542222222',
      createdAt: now,
      updatedAt: now,
      needsReview: true,
      hidden: true,
    );
    QuickUpdateOutcome? result;

    // The dialog carries the tag picker, which reads the matchmaker's own
    // tags off the database — as it does in the app, under the root providers.
    await tester.pumpWidget(
      ChangeNotifierProvider<PersonRepository>(
        create: (_) => PersonRepository(Hive.box<Person>('people')),
        child: MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () async {
                  result = await QuickUpdateDialog.show(context, draft);
                },
                child: const Text('פתיחה'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('פתיחה'));
    await tester.pumpAndSettle();
    expect(find.text('ביטול'), findsOneWidget);

    await tester.tap(find.text('ביטול'));
    await tester.pumpAndSettle();

    expect(result, QuickUpdateOutcome.cancelled);
    expect(draft.gender, Gender.unknown);
    expect(draft.religiousLevel, isNull);
    expect(draft.age, isNull);
    expect(draft.hidden, isTrue);
    expect(draft.needsReview, isTrue);
  });

  testWidgets('Hidden contacts dialog restores contacts individually', (
    WidgetTester tester,
  ) async {
    final List<String> restoredPhones = <String>[];
    final List<ContactImportCandidate> candidates = <ContactImportCandidate>[
      const ContactImportCandidate(
        deviceContactId: 'hidden-1',
        displayName: 'איש קשר מוסתר',
        phone: '050-1111111',
        normalizedPhone: '0501111111',
        alreadyExists: false,
        hasAdditionalPhones: false,
        isFilteredByName: true,
      ),
      const ContactImportCandidate(
        deviceContactId: 'hidden-2',
        displayName: 'איש קשר נוסף',
        phone: '052-2222222',
        normalizedPhone: '0522222222',
        alreadyExists: false,
        hasAdditionalPhones: false,
        isFilteredByName: true,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) {
            return TextButton(
              onPressed: () => HiddenContactsDialog.show(
                context,
                candidates: candidates,
                onRestore: (ContactImportCandidate candidate) async {
                  restoredPhones.add(candidate.normalizedPhone);
                },
              ),
              child: const Text('פתיחת מוסתרים'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('פתיחת מוסתרים'));
    await tester.pumpAndSettle();
    expect(find.text('איש קשר מוסתר'), findsOneWidget);
    expect(find.text('איש קשר נוסף'), findsOneWidget);

    await tester.tap(find.text('הצגה').first);
    await tester.pumpAndSettle();

    expect(restoredPhones, <String>['0501111111']);
    expect(find.text('איש קשר מוסתר'), findsNothing);
    expect(find.text('איש קשר נוסף'), findsOneWidget);
  });

  testWidgets('Match idea cards show all proposal names in a compact list', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2026, 7, 6);
    final Person male1 = _testPerson(
      id: 'male1',
      firstName: 'דוד',
      lastName: 'כהן',
      gender: Gender.male,
      age: 25,
      now: now,
    );
    final Person female1 = _testPerson(
      id: 'female1',
      firstName: 'שרה',
      lastName: 'לוי',
      gender: Gender.female,
      age: 23,
      now: now,
    );
    final Person male2 = _testPerson(
      id: 'male2',
      firstName: 'יוסף',
      lastName: 'פרידמן',
      gender: Gender.male,
      age: 28,
      now: now,
    );
    final Person female2 = _testPerson(
      id: 'female2',
      firstName: 'רחל',
      lastName: 'מזרחי',
      gender: Gender.female,
      age: 26,
      now: now,
    );
    final ThemeData theme = ThemeData(useMaterial3: true);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                MatchIdeaCard(
                  match: _testMatch(
                    id: 'match1',
                    personAId: male1.id,
                    personBId: female1.id,
                    now: now,
                  ),
                  male: male1,
                  female: female1,
                  onTap: () {},
                  onOpenPersonWhatsApp: (_) {},
                  onCompletePersonCard: (_) {},
                ),
                const SizedBox(height: 8),
                MatchIdeaCard(
                  match: _testMatch(
                    id: 'match2',
                    personAId: male2.id,
                    personBId: female2.id,
                    now: now,
                  ),
                  male: male2,
                  female: female2,
                  onTap: () {},
                  onOpenPersonWhatsApp: (_) {},
                  onCompletePersonCard: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump();

    for (final (String name, String age) entry in <(String, String)>[
      ('דוד כהן', ', 25'),
      ('שרה לוי', ', 23'),
      ('יוסף פרידמן', ', 28'),
      ('רחל מזרחי', ', 26'),
    ]) {
      expect(find.text(entry.$1), findsOneWidget, reason: entry.$1);
      expect(find.text(entry.$2), findsOneWidget, reason: entry.$2);
    }
  });

  testWidgets(
    'A single who does not matchmake has the short bar and no database',
    (WidgetTester tester) async {
      final Box<dynamic> settings = Hive.box<dynamic>('settings');
      await tester.runAsync(
        () => settings.put('workspace.matchmakerEnabled', 'false'),
      );
      WorkspaceStore.resetForTest();
      try {
        await tester.pumpWidget(_buildTestApp());
        await tester.pump();
        AppRouter.router.go('/home');
        await tester.pumpAndSettle();

        expect(find.byType(ShellBottomBar), findsOneWidget);
        expect(ShellBottomBar.labelsFor(matchmaker: false), <String>[
          'בית',
          'צ\'אטים',
          'פרופיל',
          'השדכנים שלי',
        ]);
        expect(find.text('השדכנים שלי'), findsWidgets);
        expect(find.text('המאגר'), findsNothing);
        expect(find.text('רעיונות'), findsNothing);
        expect(find.textContaining('למעבר לאזור'), findsNothing);
        // The database is not reachable by a link either.
        AppRouter.router.go('/people');
        await tester.pumpAndSettle();
        expect(
          AppRouter.router.routerDelegate.currentConfiguration.uri.path,
          '/home',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => settings.delete('workspace.matchmakerEnabled'),
        );
        WorkspaceStore.resetForTest();
        AppRouter.router.go('/home');
      }
    },
  );

  testWidgets(
    'The matchmaker bar has five tabs with the profile in the middle',
    (WidgetTester tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pump();
      AppRouter.router.go('/home');
      await tester.pumpAndSettle();

      expect(ShellBottomBar.labelsFor(matchmaker: true), <String>[
        'בית',
        'צ\'אטים',
        'פרופיל',
        'המאגר',
        'רעיונות',
      ]);
      // In RTL the first item is at the right: the profile face sits between
      // צ'אטים and המאגר שלי, raised above the bar.
      final Rect face = tester.getRect(
        find.byKey(const ValueKey<String>('shell-profile-face')),
      );
      final Rect bar = tester.getRect(find.byType(ShellBottomBar));
      expect((face.center.dx - bar.center.dx).abs(), lessThan(2));

      await tester.tap(
        find.byKey(const ValueKey<String>('shell-profile-face')),
      );
      await tester.pumpAndSettle();
      expect(find.text('הפרופיל שלי'), findsOneWidget);
      expect(find.text('השימוש שלי בשדכן'), findsOneWidget);
      // The bar stays: the profile is a tab.
      expect(find.byType(ShellBottomBar), findsOneWidget);
    },
  );

  testWidgets('A sideways swipe moves between the main tabs, in bar order', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/home');
    await tester.pumpAndSettle();

    int selected() =>
        tester.widget<ShellBottomBar>(find.byType(ShellBottomBar)).selected;
    expect(selected(), 0);

    // In RTL the next tab lies to the left, so a finger moving right brings
    // it in.
    await tester.flingFrom(const Offset(80, 420), const Offset(260, 0), 1200);
    await tester.pumpAndSettle();
    expect(selected(), 1);
    expect(tester.takeException(), isNull);

    await tester.flingFrom(const Offset(320, 420), const Offset(-260, 0), 1200);
    await tester.pumpAndSettle();
    expect(selected(), 0);
  });

  testWidgets('All three tabs carry the same three controls, in one order', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    // The "+" and the overflow dots — the group is one widget
    // (`ShadchanTabActions`). There is no bell anywhere since 2026-11-29.
    for (final String tab in <String>['/home', '/people', '/matches']) {
      AppRouter.router.go(tab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ShadchanTabActions), findsOneWidget, reason: tab);
      expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
      expect(find.byTooltip('התראות'), findsNothing, reason: tab);
      expect(find.byType(AppMenuButton), findsOneWidget, reason: tab);
      // The home bar stays unchanged; its main add action lives in the body.
      if (tab == '/home') {
        expect(find.byType(AddMenuButton), findsNothing, reason: tab);
      } else {
        expect(find.byIcon(Icons.add), findsWidgets, reason: tab);
      }
    }
  });

  testWidgets(
    'The home add buttons stay pinned under the search bar on scroll',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      final Finder hub = find.byType(HomeAddHub);
      // Right under the greeting, above every other block of the page.
      expect(
        tester.getTopLeft(hub).dy,
        lessThan(tester.getTopLeft(find.byType(HomeWeekBlock)).dy),
      );
      expect(
        tester.getTopLeft(hub).dy,
        greaterThan(tester.getTopLeft(find.byType(HomeGreeting)).dy),
      );
      expect(hub, findsOneWidget);
      expect(find.text('הוספת חברים'), findsOneWidget);
      expect(find.text('הוספת רעיון'), findsOneWidget);
      expect(find.byTooltip('הוספת חברים או רעיון'), findsNothing);

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      // The figures scrolled away; the search bar and the two buttons stay.
      expect(find.text('הוספת חברים').hitTestable(), findsOneWidget);
      expect(find.text('הוספת רעיון').hitTestable(), findsOneWidget);
      expect(find.byType(ShadchanAppBar).hitTestable(), findsOneWidget);
      expect(
        tester.getTopLeft(hub).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(ShadchanAppBar)).dy - 1,
        ),
      );
      // One component, never a second copy beside it.
      expect(hub, findsOneWidget);
      // And back up: the band returns to its place under the greeting.
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, 900),
      );
      await tester.pumpAndSettle();
      expect(hub, findsOneWidget);
      expect(
        tester.getTopLeft(hub).dy,
        lessThan(tester.getTopLeft(find.byType(HomeWeekBlock)).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Searching המאגר שלי opens results that go to the person', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2024, 5, 1);
    await tester.runAsync(() async {
      final Box<Person> people = Hive.box<Person>('people');
      await people.put(
        'p1',
        _testPerson(
          id: 'p1',
          firstName: 'אביגיל',
          lastName: 'שטרן',
          gender: Gender.female,
          age: 24,
          now: now,
          city: 'מודיעין',
        ),
      );
      await people.put(
        'p2',
        _testPerson(
          id: 'p2',
          firstName: 'נחמיה',
          lastName: 'ברגר',
          gender: Gender.male,
          age: 27,
          now: now,
        ),
      );
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/people');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField).first, 'אביגיל');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The panel is over the page, not merely a shorter list underneath it:
    // filtering still happens, and this is the short way through it.
    expect(find.byType(SearchResultsPanel), findsOneWidget);
    final Finder row = find.descendant(
      of: find.byType(SearchResultsPanel),
      matching: find.text('אביגיל שטרן'),
    );
    expect(row, findsOneWidget);
    // One result, on its own row: the other friend does not match.
    expect(
      find.descendant(
        of: find.byType(SearchResultsPanel),
        matching: find.byType(SearchResultRow),
      ),
      findsOneWidget,
    );

    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // The push waits a moment for the keyboard to go down before it happens —
    // see `pushLeavingSearch`, and the smeared hero it exists to prevent.
    await tester.pumpAndSettle();

    // Straight to the profile, rather than back to a narrowed list to scan.
    expect(find.byType(SearchResultsPanel), findsNothing);
    expect(find.byType(PersonDetailScreen), findsOneWidget);
    expect(find.text('אביגיל שטרן'), findsWidgets);
  });

  testWidgets('Searching רעיונות opens results that go to the proposal', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2024, 5, 1);
    await tester.runAsync(() async {
      final Box<Person> people = Hive.box<Person>('people');
      final Person male = _testPerson(
        id: 'm1',
        firstName: 'שמואל',
        lastName: 'רוט',
        gender: Gender.male,
        age: 27,
        now: now,
      );
      final Person female = _testPerson(
        id: 'f1',
        firstName: 'תמר',
        lastName: 'אלמוג',
        gender: Gender.female,
        age: 25,
        now: now,
      );
      await people.put(male.id, male);
      await people.put(female.id, female);
      await Hive.box<MatchIdea>('matches').put(
        'match1',
        _testMatch(
          id: 'match1',
          personAId: male.id,
          personBId: female.id,
          now: now,
        ),
      );
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField).first, 'תמר');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SearchResultsPanel), findsOneWidget);
    final Finder rows = find.descendant(
      of: find.byType(SearchResultsPanel),
      matching: find.byType(SearchResultRow),
    );
    // The person whose name matched, then the idea itself.
    expect(rows, findsNWidgets(2));
    expect(find.text('אנשים'), findsOneWidget);
    // "רעיונות" heads the results, and is also the tab's name in the bar.
    expect(
      find.descendant(
        of: find.byType(SearchResultsPanel),
        matching: find.text('רעיונות'),
      ),
      findsOneWidget,
    );

    await tester.tap(rows.last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The panel and the query are gone, and the proposal is on the list.
    expect(find.byType(SearchResultsPanel), findsNothing);
    expect(find.text('שמואל רוט'), findsWidgets);
  });

  testWidgets('The search key closes the suggestions and keeps the results', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2024, 5, 1);
    await tester.runAsync(() async {
      final Box<Person> people = Hive.box<Person>('people');
      for (final Person person in <Person>[
        _testPerson(
          id: 'm1',
          firstName: 'שמואל',
          lastName: 'רוט',
          gender: Gender.male,
          age: 27,
          now: now,
        ),
        _testPerson(
          id: 'f1',
          firstName: 'תמר',
          lastName: 'אלמוג',
          gender: Gender.female,
          age: 25,
          now: now,
        ),
        _testPerson(
          id: 'm2',
          firstName: 'יונתן',
          lastName: 'לוי',
          gender: Gender.male,
          age: 28,
          now: now,
        ),
        _testPerson(
          id: 'f2',
          firstName: 'נועה',
          lastName: 'ברק',
          gender: Gender.female,
          age: 26,
          now: now,
        ),
      ]) {
        await people.put(person.id, person);
      }
      final Box<MatchIdea> matches = Hive.box<MatchIdea>('matches');
      await matches.put(
        'match1',
        _testMatch(id: 'match1', personAId: 'm1', personBId: 'f1', now: now),
      );
      await matches.put(
        'match2',
        _testMatch(id: 'match2', personAId: 'm2', personBId: 'f2', now: now),
      );
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.textContaining('נועה'), findsWidgets);
    await tester.enterText(find.byType(TextField).first, 'תמר');
    await tester.pump();
    expect(find.byType(SearchResultsPanel), findsOneWidget);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // No suggestion was picked: the panel is gone, the query stays, and the
    // list is every idea that matches it — and only those.
    expect(find.byType(SearchResultsPanel), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'תמר',
    );
    expect(find.textContaining('נועה'), findsNothing);
    expect(find.textContaining('תמר'), findsWidgets);
  });

  testWidgets('Picking a name in the ideas search shows all of their ideas', (
    WidgetTester tester,
  ) async {
    final DateTime now = DateTime(2024, 5, 1);
    await tester.runAsync(() async {
      final Box<Person> people = Hive.box<Person>('people');
      for (final Person person in <Person>[
        _testPerson(
          id: 'm1',
          firstName: 'שמואל',
          lastName: 'רוט',
          gender: Gender.male,
          age: 27,
          now: now,
        ),
        _testPerson(
          id: 'm2',
          firstName: 'יונתן',
          lastName: 'לוי',
          gender: Gender.male,
          age: 28,
          now: now,
        ),
        _testPerson(
          id: 'f1',
          firstName: 'תמר',
          lastName: 'אלמוג',
          gender: Gender.female,
          age: 25,
          now: now,
        ),
        _testPerson(
          id: 'f2',
          firstName: 'תמרה',
          lastName: 'ברק',
          gender: Gender.female,
          age: 26,
          now: now,
        ),
      ]) {
        await people.put(person.id, person);
      }
      final Box<MatchIdea> matches = Hive.box<MatchIdea>('matches');
      await matches.put(
        'match1',
        _testMatch(id: 'match1', personAId: 'm1', personBId: 'f1', now: now),
      );
      await matches.put(
        'match2',
        _testMatch(id: 'match2', personAId: 'm2', personBId: 'f1', now: now),
      );
      await matches.put(
        'match3',
        _testMatch(id: 'match3', personAId: 'm1', personBId: 'f2', now: now),
      );
    });

    await tester.pumpWidget(_buildTestApp());
    await tester.pump();
    AppRouter.router.go('/matches');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.enterText(find.byType(TextField).first, 'תמר');
    await tester.pump();
    // Two people match the letters, and three ideas carry one of them.
    Finder inPanel(String text) => find.descendant(
      of: find.byType(SearchResultsPanel),
      matching: find.text(text),
    );
    expect(inPanel('תמר אלמוג'), findsOneWidget);
    expect(inPanel('תמרה ברק'), findsOneWidget);

    await tester.tap(inPanel('תמר אלמוג'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Her name in the field, the panel gone, and exactly her two ideas.
    expect(find.byType(SearchResultsPanel), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'תמר אלמוג',
    );
    expect(find.textContaining('יונתן'), findsWidgets);
    expect(find.textContaining('תמרה'), findsNothing);
  });
}

Person _testPerson({
  required String id,
  required String firstName,
  required String lastName,
  required Gender gender,
  required int age,
  required DateTime now,
  String? phone,
  String? description,
  String? city,
  ReligiousLevel? religiousLevel = ReligiousLevel.datiLeumi,
}) {
  return Person(
    id: id,
    firstName: firstName,
    lastName: lastName,
    gender: gender,
    manualAge: age,
    // Age and style are hard conditions for a match (2026-11-21).
    religiousLevel: religiousLevel,
    phone: phone,
    description: description,
    city: city,
    createdAt: now,
    updatedAt: now,
  );
}

MatchIdea _testMatch({
  required String id,
  required String personAId,
  required String personBId,
  required DateTime now,
  DateTime? reminderDate,
}) {
  return MatchIdea(
    id: id,
    personAId: personAId,
    personBId: personBId,
    status: MatchStatus.idea,
    currentHandler: CurrentHandler.me,
    createdAt: now,
    updatedAt: now,
    reminderDate: reminderDate,
  );
}

/// Scrolls to the foot of the action list and taps "עוד" until every row is
/// shown and the link reads "לכל הלוח".
Future<void> _showWholeActionList(WidgetTester tester) async {
  for (int i = 0; i < 10; i++) {
    await _scrollHomeTo(
      tester,
      find.byWidgetPredicate(
        (Widget w) => w is Text && (w.data == 'לכל הלוח' || w.data == 'עוד'),
      ),
    );
    if (find.text('לכל הלוח').evaluate().isNotEmpty) return;
    await tester.tap(find.text('עוד'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Scrolls the home page down until [target] is built and on screen — the
/// action list is the last thing on the page, below a lazy list.
Future<void> _scrollHomeTo(WidgetTester tester, Finder target) async {
  for (int i = 0; i < 40 && target.evaluate().isEmpty; i++) {
    await tester.drag(
      find.byType(CustomScrollView).hitTestable().first,
      const Offset(0, -300),
    );
    await tester.pump();
  }
  await tester.ensureVisible(target);
  await tester.pump();
}

Widget _buildTestApp() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<PersonRepository>(
        create: (_) => PersonRepository(Hive.box<Person>('people')),
      ),
      ChangeNotifierProvider<MatchRepository>(
        create: (_) => MatchRepository(
          Hive.box<MatchIdea>('matches'),
          Hive.box<MatchNote>('match_notes'),
        ),
      ),
      ChangeNotifierProvider<ThemeModeProvider>(
        create: (_) => ThemeModeProvider(Hive.box<dynamic>('settings')),
      ),
      ChangeNotifierProvider<UserProfileProvider>(
        create: (_) => UserProfileProvider(Hive.box<dynamic>('settings')),
      ),
      ChangeNotifierProvider<PersonalCardProvider>(
        create: (_) => PersonalCardProvider(Hive.box<dynamic>('settings')),
      ),
      ChangeNotifierProvider<PersonalAreaProvider>(
        create: (_) => PersonalAreaProvider(enabled: false),
      ),
      ChangeNotifierProvider<CardAccessProvider>(
        create: (BuildContext context) => CardAccessProvider(
          people: context.read<PersonRepository>(),
          enabled: false,
        ),
      ),
      ChangeNotifierProvider<InboxProvider>(
        create: (_) => InboxProvider(enabled: false),
      ),
      // Lazy, so this only costs anything if a test actually routes to the
      // profile. See `_buildProfileTestApp` for why Firebase is kept out.
      ChangeNotifierProvider<AccountProvider>(
        create: (_) => AccountProvider(connect: () async {}),
      ),
      ChangeNotifierProvider<SyncProvider>(
        create: (_) =>
            SyncProvider(Hive.box<dynamic>('settings'), enabled: false),
      ),
      // Same seam, same reason: disabled, the tips provider serves whatever is
      // in the local cache and never reaches Firebase.
      ChangeNotifierProvider<TipsProvider>(
        create: (_) =>
            TipsProvider(Hive.box<dynamic>('settings'), enabled: false),
      ),
      // The community layer reads the local ledgers and nothing else until
      // Firebase is up, which it never is in a test — so it needs no stub, only
      // to exist.
      ChangeNotifierProvider<CommunityProvider>(
        create: (_) => CommunityProvider(connect: () async {}),
      ),
      ChangeNotifierProvider<SupportInboxProvider>(
        create: (_) =>
            SupportInboxProvider(Hive.box<dynamic>('settings'), enabled: false),
      ),
    ],
    // Same seam once more: the store check reaches SharedPreferences and an
    // http client through `Upgrader.initialize()`, neither of which exists
    // under `flutter test`.
    child: const App(checkForUpdates: false),
  );
}

Widget _buildProfileTestApp({Widget? home}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<PersonRepository>(
        create: (_) => PersonRepository(Hive.box<Person>('people')),
      ),
      ChangeNotifierProvider<MatchRepository>(
        create: (_) => MatchRepository(
          Hive.box<MatchIdea>('matches'),
          Hive.box<MatchNote>('match_notes'),
        ),
      ),
      ChangeNotifierProvider<ThemeModeProvider>(
        create: (_) => ThemeModeProvider(Hive.box<dynamic>('settings')),
      ),
      ChangeNotifierProvider<UserProfileProvider>(
        create: (_) => UserProfileProvider(Hive.box<dynamic>('settings')),
      ),
      ChangeNotifierProvider<PersonalCardProvider>(
        create: (_) => PersonalCardProvider(Hive.box<dynamic>('settings')),
      ),
      ChangeNotifierProvider<PersonalAreaProvider>(
        create: (_) => PersonalAreaProvider(enabled: false),
      ),
      ChangeNotifierProvider<CardAccessProvider>(
        create: (BuildContext context) => CardAccessProvider(
          people: context.read<PersonRepository>(),
          enabled: false,
        ),
      ),
      ChangeNotifierProvider<InboxProvider>(
        create: (_) => InboxProvider(enabled: false),
      ),
      // Firebase is never reached under `flutter test`: `initializeApp` would
      // hang inside the fake-async zone and leave its deadline timer pending.
      // The provider settles on "not ready", which is exactly the state the
      // account section has to be able to draw.
      ChangeNotifierProvider<AccountProvider>(
        create: (_) => AccountProvider(connect: () async {}),
      ),
      ChangeNotifierProvider<SyncProvider>(
        create: (_) =>
            SyncProvider(Hive.box<dynamic>('settings'), enabled: false),
      ),
      // Same seam, same reason: disabled, the tips provider serves whatever is
      // in the local cache and never reaches Firebase.
      ChangeNotifierProvider<TipsProvider>(
        create: (_) =>
            TipsProvider(Hive.box<dynamic>('settings'), enabled: false),
      ),
      // The community layer reads the local ledgers and nothing else until
      // Firebase is up, which it never is in a test — so it needs no stub, only
      // to exist.
      ChangeNotifierProvider<CommunityProvider>(
        create: (_) => CommunityProvider(connect: () async {}),
      ),
      ChangeNotifierProvider<SupportInboxProvider>(
        create: (_) =>
            SupportInboxProvider(Hive.box<dynamic>('settings'), enabled: false),
      ),
    ],
    child: MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: home ?? const ProfileScreen(),
      ),
    ),
  );
}

/// A line drawn with the app's own glyphs in it ("דוד ♥ שרה").
Finder _glyphText(String text) =>
    find.byWidgetPredicate((Widget w) => w is AppGlyphText && w.text == text);
