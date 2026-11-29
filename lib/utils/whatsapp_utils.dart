import 'package:shadchan/services/analytics_service.dart';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:shadchan/models/person.dart';
import 'package:shadchan/services/telemetry.dart';
import 'package:shadchan/utils/community_links.dart';
import 'package:shadchan/utils/enums.dart';
import 'package:shadchan/utils/phone_utils.dart';
import 'package:shadchan/services/card_photo_privacy.dart';
import 'package:shadchan/utils/share_utils.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class WhatsAppUtils {
  static const String onboardingMessageKey = 'whatsappOnboardingMessage';
  static const String defaultOnboardingMessage = '''
היי 👋🏽 מה קורה?
אני עושה איזה מאגר היכרויות קטן ואישי לחברים, וחשבתי עליך 🙂
אם זה רלוונטי - אשמח לכמה משפטים על עצמך ו- 2-3 תמונות
מתאים לך?''';

  /// The "בקש פרטים" message opened from a profile that is missing a card. The
  /// wording is gendered by the recipient. Once the matchmaker saves a custom
  /// version it is used as-is for everyone.
  static const String detailsRequestMessageKey =
      'whatsappDetailsRequestMessage';

  static const String _detailsRequestMale = '''
היי! אני חושב על חברים לשידוכים ואשמח לחשוב גם עליך 😊
תרצה לשלוח לי כרטיס שלך ותמונה?
ואם מתאים לך, אפשר גם לכתוב לי בהודעה נפרדת כמה מילים על מה אתה מחפש, כדי שאוכל לדייק יותר בהצעות.''';

  static const String _detailsRequestFemale = '''
היי! אני חושב על חברים לשידוכים ואשמח לחשוב גם עלייך 😊
תרצי לשלוח לי כרטיס שלך ותמונה?
ואם מתאים לך, אפשר גם לכתוב לי בהודעה נפרדת כמה מילים על מה את מחפשת, כדי שאוכל לדייק יותר בהצעות.''';

  /// The gendered default request-details text (no custom override applied).
  static String defaultDetailsRequestMessage(Gender gender) {
    return gender == Gender.female
        ? _detailsRequestFemale
        : _detailsRequestMale;
  }

  /// The request-details text to actually use: the matchmaker's saved custom
  /// text when present, otherwise the gendered default.
  static String currentDetailsRequestMessage(Gender gender) {
    if (Hive.isBoxOpen('settings')) {
      final Box<dynamic> box = Hive.box<dynamic>('settings');
      final String? saved = box.get(detailsRequestMessageKey) as String?;
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    }
    return defaultDetailsRequestMessage(gender);
  }

  /// Whether the matchmaker has saved a custom request-details text.
  static bool hasCustomDetailsRequestMessage() {
    if (!Hive.isBoxOpen('settings')) {
      return false;
    }
    final String? saved =
        Hive.box<dynamic>('settings').get(detailsRequestMessageKey) as String?;
    return saved != null && saved.trim().isNotEmpty;
  }

  static Future<void> saveDetailsRequestMessage(String message) async {
    final Box<dynamic> box = Hive.box<dynamic>('settings');
    await box.put(detailsRequestMessageKey, message.trim());
  }

  static Future<void> resetDetailsRequestMessage() async {
    await Hive.box<dynamic>('settings').delete(detailsRequestMessageKey);
  }

  /// Opens WhatsApp with the request-details message pre-filled (editable
  /// before sending). Returns false when the person has no valid phone number.
  ///
  /// **This is the only shape a details request ever travels in**, whether it
  /// was asked for from one friend's profile or from a group of nine on המאגר
  /// שלי — see `BulkDetailsRequestSheet`, which is this call in a queue. A
  /// `wa.me` link carries exactly one number, and there is no address of any
  /// kind for several, so a group is a series of these and not a broadcast.
  static Future<bool> openDetailsRequest(Person person) async {
    final String? phone = PhoneUtils.toWhatsAppNumber(person.phone);
    if (phone == null) {
      return false;
    }

    return launchUrl(
      Uri.https('wa.me', '/$phone', <String, String>{
        'text': currentDetailsRequestMessage(person.gender),
      }),
      mode: LaunchMode.externalApplication,
    );
  }

  static Uri? buildChatUri(Person person, {String? onboardingMessage}) {
    final String? phone = PhoneUtils.toWhatsAppNumber(person.phone);
    if (phone == null) {
      return null;
    }

    if (person.needsReview) {
      return Uri.https('wa.me', '/$phone', <String, String>{
        'text': _normalizeMessage(onboardingMessage),
      });
    }

    return Uri.https('wa.me', '/$phone');
  }

  static Future<bool> openChat(Person person) async {
    final String? message = person.needsReview
        ? currentOnboardingMessage()
        : null;
    final Uri? uri = buildChatUri(person, onboardingMessage: message);
    if (uri == null) {
      return false;
    }
    Analytics.log(AnalyticsEvent.whatsapp_opened, <String, Object?>{
      'kind': message == null ? 'chat' : 'details_request',
    });

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Opens a chat with an arbitrary number (used for a candidate's contact
  /// person, who is not a [Person] in the database). Returns false when the
  /// number is missing or not a valid phone number.
  static Future<bool> openChatWithPhone(String? rawPhone) async {
    final String? phone = PhoneUtils.toWhatsAppNumber(rawPhone);
    if (phone == null) {
      return false;
    }

    return launchUrl(
      Uri.https('wa.me', '/$phone'),
      mode: LaunchMode.externalApplication,
    );
  }

  /// Hands [text] to WhatsApp with no chat chosen: WhatsApp asks whom to
  /// send it to, and nothing is sent until the person presses send. Used by
  /// "שליחה ב־WhatsApp" on a chat message.
  static Future<bool> shareText(String text) async {
    final String body = text.trim();
    if (body.isEmpty) return false;
    try {
      return await launchUrl(
        Uri.https('wa.me', '/', <String, String>{'text': body}),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  /// Opens a chat with [rawPhone] with [text] already typed in the composer.
  /// Nothing is sent until the person presses send.
  static Future<bool> openChatWithText(String? rawPhone, String text) async {
    final String? phone = PhoneUtils.toWhatsAppNumber(rawPhone);
    if (phone == null) {
      return false;
    }
    return launchUrl(
      Uri.https('wa.me', '/$phone', <String, String>{'text': text}),
      mode: LaunchMode.externalApplication,
    );
  }

  /// Sends [card]'s saved card to [recipient] — **straight into their chat**
  /// where the platform allows it. Returns false when the recipient has no
  /// valid number or the card has nothing worth sending.
  ///
  /// Every photo goes with the text, as one share and with the text once —
  /// the same package [ShareUtils.shareCard] sends everywhere else:
  ///
  /// * **Android** hands WhatsApp the photos and the text with the chat
  ///   already chosen (the `jid` extra — see `MainActivity.sendToWhatsAppChat`),
  ///   the text as the caption of the first photo only.
  /// * **iOS** has no API that puts files into one named chat. A card with
  ///   photos goes through the share sheet, photos and text together, and the
  ///   matchmaker picks the chat there; a card that is only text opens the
  ///   recipient's chat with it ready to send.
  static Future<bool> sendCardTo(
    Person recipient,
    Person card, {
    Rect? origin,
  }) async {
    final String text = (card.description ?? '').trim();
    final List<String> photos = ShareUtils.existingPhotos(
      CardPhotoPrivacy.shareable(card),
    );
    if (text.isEmpty && photos.isEmpty) {
      return false;
    }
    Analytics.log(AnalyticsEvent.whatsapp_opened, <String, Object?>{
      'kind': 'send_card',
    });
    final String? phone = PhoneUtils.toWhatsAppNumber(recipient.phone);
    if (phone == null) {
      Telemetry.failed(AppFeature.whatsapp_share, 'send_card', 'no_phone');
      return false;
    }

    // Credited like every other way a card leaves the app.
    final String message = CommunityLinks.creditCard(text);

    if (Platform.isAndroid) {
      try {
        final bool? sent = await ShareUtils.cardChannel.invokeMethod<bool>(
          'sendToChat',
          <String, Object>{'phone': phone, 'text': message, 'paths': photos},
        );
        if (sent == true) {
          Telemetry.completed(AppFeature.whatsapp_share, 'send_card');
          return true;
        }
      } on PlatformException {
        // Falls through below.
      } on MissingPluginException {
        // Same — a test, or an engine without the channel.
      }
    }

    // No way to address the photos to the chat: rather than drop them, the
    // whole card goes through the share sheet.
    if (photos.isNotEmpty) {
      return ShareUtils.shareCard(
        text: text,
        photoPaths: photos,
        origin: origin,
      );
    }
    final bool opened = await launchUrl(
      Uri.https('wa.me', '/$phone', <String, String>{'text': message}),
      mode: LaunchMode.externalApplication,
    );
    if (opened) {
      Telemetry.completed(AppFeature.whatsapp_share, 'send_card');
    } else {
      Telemetry.failed(AppFeature.whatsapp_share, 'send_card', 'not_opened');
    }
    return opened;
  }

  /// Whether [card] has anything to send at all — text, photos, or both.
  static bool hasSendableCard(Person? card) {
    if (card == null) {
      return false;
    }
    return (card.description ?? '').trim().isNotEmpty ||
        CardPhotoPrivacy.shareable(
          card,
        ).any((String path) => File(path).existsSync());
  }

  static String currentOnboardingMessage() {
    if (!Hive.isBoxOpen('settings')) {
      return defaultOnboardingMessage;
    }

    final Box<dynamic> box = Hive.box<dynamic>('settings');
    final String? savedMessage = box.get(onboardingMessageKey) as String?;
    return _normalizeMessage(savedMessage);
  }

  static Future<void> saveOnboardingMessage(String message) async {
    final Box<dynamic> box = Hive.box<dynamic>('settings');
    await box.put(onboardingMessageKey, _normalizeMessage(message));
  }

  static Future<void> resetOnboardingMessage() async {
    final Box<dynamic> box = Hive.box<dynamic>('settings');
    await box.delete(onboardingMessageKey);
  }

  static String _normalizeMessage(String? message) {
    final String trimmed = message?.trim() ?? '';
    return trimmed.isEmpty ? defaultOnboardingMessage : trimmed;
  }
}
