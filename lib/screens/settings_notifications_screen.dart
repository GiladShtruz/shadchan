import 'package:flutter/material.dart';
import 'package:shadchan/services/notification_preferences.dart';
import 'package:shadchan/widgets/settings_widgets.dart';

/// "התראות" — one switch: whether a new chat message reaches the phone.
///
/// Since 2026-11-29 a chat message is the only thing the app pushes. Every
/// other piece of activity (a friend who joined, an approved access, an idea
/// to look at again) is shown where it belongs inside the app and in
/// "מה חדש אצלי" — there is nothing to switch on or off for it, so no switch
/// is offered.
class SettingsNotificationsScreen extends StatelessWidget {
  const SettingsNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('התראות')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: NotificationPreferences.instance,
          builder: (BuildContext context, _) {
            final NotificationPreferences prefs =
                NotificationPreferences.instance;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: Text(
                    'הטלפון מקבל התראה רק על הודעה חדשה בצ׳אט. כל השאר — '
                    'רעיונות, חברים, גישה ושיתופים — מופיע בתוך האפליקציה '
                    'וב„מה חדש אצלי”.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                SettingsGroup(
                  title: 'התראות לטלפון',
                  children: <Widget>[
                    SwitchListTile(
                      key: const ValueKey<String>('notif:chats'),
                      secondary: Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(NotificationCategory.chats.label),
                      subtitle: Text(NotificationCategory.chats.description),
                      value: prefs.wants(NotificationCategory.chats),
                      onChanged: (bool on) =>
                          prefs.set(NotificationCategory.chats, enabled: on),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
