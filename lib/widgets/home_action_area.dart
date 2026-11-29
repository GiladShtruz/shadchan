import 'package:flutter/material.dart';
import 'package:shadchan/utils/app_tokens.dart';
import 'package:shadchan/widgets/matchmaker_rank_badge.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shadchan/dialogs/add_people_dialog.dart';
import 'package:shadchan/providers/match_repository.dart';
import 'package:shadchan/providers/person_repository.dart';
import 'package:shadchan/providers/user_profile_provider.dart';
import 'package:shadchan/utils/app_colors.dart';
import 'package:shadchan/utils/activity_stats.dart';
import 'package:shadchan/utils/dating_history.dart';
import 'package:shadchan/utils/enums.dart';
import 'package:shadchan/utils/home_progress.dart';
import 'package:shadchan/utils/weekly_pace.dart';
import 'package:shadchan/widgets/home_add_hub.dart';
import 'package:shadchan/widgets/app_glyphs.dart';
import 'package:shadchan/utils/matchmaker_rank.dart';

T? _maybeWatch<T>(BuildContext context) {
  try {
    return Provider.of<T>(context);
  } on ProviderNotFoundException {
    return null;
  }
}

T? _maybeRead<T>(BuildContext context) {
  try {
    return Provider.of<T>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

/// "הוספת חברים" | "הוספת רעיון" — the home page's two main buttons.
///
/// **No title over them any more.** "מה עושים עכשיו?" was one more line
/// between the figures and the buttons; the buttons say what they do. What is
/// worth doing next is the list under them, headed [nextStepTitle].
///
/// On the home page the row sits **right under the greeting** and is pinned
/// ([pinnedSliver], 2026-11-29): everything below it scrolls under, and once
/// it reaches the search row it stays there, against it. It is the same
/// widget in both states — the band only loses a little of its air as it
/// docks, so there is never a second copy and never a jump.
class HomeActionArea extends StatelessWidget {
  const HomeActionArea({super.key});

  /// The heading over the list of what to do next, under the two buttons.
  static const String nextStepTitle = 'הפעולה הבאה שלך';

  /// The air above and below the row: a little more where it first sits
  /// under the greeting, a little less once it is docked under the search.
  static const double _restPadding = 10;
  static const double _dockedPadding = 5;

  /// The two buttons as a pinned sliver, [inset] from the page's edges.
  static Widget pinnedSliver(BuildContext context, {required double inset}) {
    final double hub = HomeAddHub.heightFor(MediaQuery.textScalerOf(context));
    return SliverPersistentHeader(
      pinned: true,
      delegate: _PinnedActionsDelegate(hub: hub, inset: inset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Gender? gender = _maybeWatch<UserProfileProvider>(context)?.gender;
    return HomeAddHub(
      gender: gender,
      onAddPeople: () => AddPeopleDialog.show(context),
      onAddIdea: () => context.push('/matches/add'),
    );
  }
}

class _PinnedActionsDelegate extends SliverPersistentHeaderDelegate {
  _PinnedActionsDelegate({required this.hub, required this.inset});

  /// The buttons' own height — the same in both states.
  final double hub;
  final double inset;

  @override
  double get minExtent => hub + HomeActionArea._dockedPadding * 2;

  @override
  double get maxExtent => hub + HomeActionArea._restPadding * 2;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final ThemeData theme = Theme.of(context);
    // The page's own ground, so what scrolls under the band is hidden; and
    // a hairline under it once something does, so the band reads as the top
    // of the page rather than as one more row.
    final bool covering = overlapsContent || shrinkOffset > 0;
    // The band gives up its extra air as it scrolls, never the buttons'.
    final double extent = (maxExtent - shrinkOffset).clamp(
      minExtent,
      maxExtent,
    );
    final double vertical = (extent - hub) / 2;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: covering
            ? Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                  width: 0.6,
                ),
              )
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: inset, vertical: vertical),
        child: const HomeActionArea(),
      ),
    );
  }

  @override
  bool shouldRebuild(_PinnedActionsDelegate oldDelegate) =>
      oldDelegate.hub != hub || oldDelegate.inset != inset;
}

/// The heading over the list of what to do next.
class HomeNextStepTitle extends StatelessWidget {
  const HomeNextStepTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      HomeActionArea.nextStepTitle,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
    );
  }
}

/// The compact progress line between "הפעולה הבאה שלך" and its list.
///
/// **Up to a hundred friends, building the database is the goal**: the staged
/// milestones 10 → 25 → 50 → 100 ("73/100 חברים במאגר · עוד 27 ליעד הבא").
///
/// **From a hundred, a real figure of the matchmaker's own** — the ideas they
/// opened, the friends who went out or married thanks to them — as the next
/// step ("הוסף את הרעיון הבא שלך · כבר פתחת 24 רעיונות"). The switch is made
/// once, when the database first reaches a hundred ([WeeklyPaces.unlocked]),
/// and is not undone by a clean-up that takes it back under. See
/// [HomeProgress].
class HomeWeeklyProgress extends StatelessWidget {
  const HomeWeeklyProgress({super.key});

  /// The line, read from the repositories.
  static HomeProgress progressFor({
    required PersonRepository people,
    required MatchRepository matches,
    Gender? gender,
    DateTime? now,
  }) {
    final int friends = people.databaseCount;
    if (!WeeklyPaces.unlocked(friends)) {
      return HomeProgress.milestone(friends);
    }
    final ActivityBreakdown all = ActivityStats.allTime(
      people: people.getAll(),
      matches: matches.getAll(),
      matchStatusEvents: matches.getAllStatusEvents(),
      excludedFromDating: DatingCountExclusions.all(),
    );
    // From a hundred friends: the way to the next rank, by ideas opened.
    return HomeProgress.rank(ideas: all.ideas, gender: gender);
  }

  @override
  Widget build(BuildContext context) {
    final HomeProgress progress = progressFor(
      people: context.watch<PersonRepository>(),
      matches: context.watch<MatchRepository>(),
      gender: _maybeWatch<UserProfileProvider>(context)?.gender,
    );
    final ThemeData theme = Theme.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final bool full = progress.progress >= 1;
    final Color fill = full
        ? (dark ? AppColors.statusDatingDm : AppColors.statusDating)
        : (dark ? AppColors.secondaryDarkDm : context.tokens.ctaAccent);
    final String? sub = progress.subline;
    final int? ideas = progress.rankIdeas;
    // Clean and compact, no card of its own: the line, a thin scale, and —
    // for a rank — one small line on what is next. It reads as the head of
    // the action list under it, not as a block beside it.
    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            if (ideas != null) ...<Widget>[
              RankMark(
                level: MatchmakerRanks.current(ideas).level,
                size: 20,
                color: fill,
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                progress.line,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: progress.progress),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double value, _) =>
                LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  backgroundColor: dark
                      ? AppColors.primaryLightDarkDm
                      : context.tokens.maleWash,
                  valueColor: AlwaysStoppedAnimation<Color>(fill),
                ),
          ),
        ),
        if (sub != null) ...<Widget>[
          const SizedBox(height: 5),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
    return Semantics(
      label: <String>[progress.line, ?sub].join(' · '),
      excludeSemantics: true,
      button: ideas != null,
      child: ideas == null
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: body,
            )
          : InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => MatchmakerRankSheet.show(
                context,
                ideas: ideas,
                gender: _maybeRead<UserProfileProvider>(context)?.gender,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: body,
              ),
            ),
    );
  }
}
