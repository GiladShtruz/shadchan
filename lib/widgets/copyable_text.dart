import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shadchan/widgets/app_notice.dart';

/// Text a long press offers to copy — "מה חשוב לדעת עליי", "מה אני מחפש/ת",
/// a card's free text. Drawn exactly like a [Text]; only the long press is
/// added, so nothing about the page's look changes.
class CopyableText extends StatelessWidget {
  const CopyableText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  static Future<void> copy(BuildContext context, String text) async {
    final OverlayState? notices = AppNotice.capture(context);
    await Clipboard.setData(ClipboardData(text: text));
    AppNotice.showOn(notices, 'הטקסט הועתק', atBottom: true);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: text.trim().isEmpty ? null : () => copy(context, text),
      child: Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
      ),
    );
  }
}
