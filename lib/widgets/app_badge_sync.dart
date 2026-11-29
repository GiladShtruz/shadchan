import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:shadchan/services/chat_service.dart';

/// Keeps the number on the app's icon equal to the number on the צ'אטים tab:
/// conversations with something unread.
///
/// Chats are the only thing pushed to the phone (2026-11-29), so they are the
/// only thing the icon counts. A push that arrives while the app is closed
/// sets the icon from the server's own count of those conversations; the next
/// time the app is open this puts it right again.
class AppBadgeSync extends StatefulWidget {
  const AppBadgeSync({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// Off in widget tests, where there is no platform to badge.
  final bool enabled;

  @override
  State<AppBadgeSync> createState() => _AppBadgeSyncState();
}

class _AppBadgeSyncState extends State<AppBadgeSync> {
  int? _shown;

  @override
  void initState() {
    super.initState();
    ChatService.unread.addListener(_onChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onChange());
  }

  @override
  void dispose() {
    ChatService.unread.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    final int count = ChatService.unread.value;
    if (!widget.enabled || count == _shown) {
      return;
    }
    _shown = count;
    AppBadgePlus.updateBadge(count).catchError((Object error) {
      debugPrint('AppBadgeSync: $error');
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
