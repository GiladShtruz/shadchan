import 'package:shadchan/screens/people_screen.dart';
import 'package:shadchan/services/auto_match_rules.dart';
import 'package:shadchan/services/card_link_consent.dart';
import 'package:shadchan/services/card_photo_privacy.dart';
import 'package:shadchan/services/chat_service.dart';
import 'package:shadchan/services/community_profile_store.dart';
import 'package:shadchan/services/community_prompts_store.dart';
import 'package:shadchan/services/deleted_matches_store.dart';
import 'package:shadchan/services/home_board_store.dart';
import 'package:shadchan/services/home_search_filter_store.dart';
import 'package:shadchan/services/idea_attention.dart';
import 'package:shadchan/services/network_sharing.dart';
import 'package:shadchan/services/notification_preferences.dart';
import 'package:shadchan/services/own_card_mirror.dart';
import 'package:shadchan/services/personal_helpers_store.dart';
import 'package:shadchan/services/recent_activity_store.dart';
import 'package:shadchan/services/reminder_log.dart';
import 'package:shadchan/services/score_ledger.dart';
import 'package:shadchan/services/shared_ideas.dart';
import 'package:shadchan/services/tag_library.dart';
import 'package:shadchan/services/workspace_store.dart';
import 'package:shadchan/utils/card_updates_seen.dart';
import 'package:shadchan/utils/home_board_feed.dart';
import 'package:shadchan/utils/suggestion_dismissals.dart';
import 'package:shadchan/widgets/first_visit_tip.dart';
import 'package:shadchan/widgets/home_partner_matchmakers.dart';

/// The stores that keep a setting in memory, made to read it again.
///
/// Most of them answer from a value held since it was last written — that is
/// what lets a write land on disk a microtask later without the screen
/// flickering. It also means a value that arrived from the account (a board
/// pinned on the other phone, a dismissed suggestion, a reminder seen) would
/// stay invisible here until the app restarted. Called whenever the account
/// changes the `settings` box.
abstract final class LocalSettingCaches {
  static void forgetAll() {
    WorkspaceStore.forgetCache();
    PersonalHelpersStore.forgetCache();
    TagLibrary.forgetCache();
    NewIdeaRotation.forgetCache();
    HomeSearchFilterStore.forgetCache();
    CardUpdatesSeen.forgetCache();
    BoardAllCategories.forgetCache();
    BoardSeen.forgetCache();
    FirstVisitTips.forgetCache();
    CommunityPromptsStore.forgetCache();
    CommunityProfileStore.forgetCache();
    PeopleSortDefault.forgetCache();
    PeopleViewChoice.forgetCache();
    HomeBoardStore.instance.forgetCache();
    ReminderLog.instance.forgetCache();
    NotificationPreferences.instance.forgetCache();
    CardPhotoPrivacy.forgetCache();
    RecentActivityStore.instance.forgetCache();
    DeletedMatchesStore.instance.forgetCache();
    AutoMatchRules.forgetCache();
    OwnCardMirror.forgetCache();
    CardLinkConsent.forgetCache();
    NetworkSharing.forgetCache();
    PartnerCarouselHidden.forgetCache();
    ChatArchive.forgetCache();
    SharedIdeas.forgetCache();
    IdeaAttention.forgetCache();
    ScoreLedger.forgetCache();
  }
}
