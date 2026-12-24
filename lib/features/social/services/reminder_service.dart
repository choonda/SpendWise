import 'package:url_launcher/url_launcher.dart';
import '../../../core/utils/currency_converter.dart';
import '../../../core/models/social_debt.dart';

class ReminderService {
  /// Launches WhatsApp with a pre-filled reminder message.
  static Future<void> sendWhatsAppReminder(Debtor debtor, String description) async {
    final message = 'Hi ${debtor.name}, just a friendly reminder for the MYR ${CurrencyConverter.format(debtor.amount)} for "$description". Thank you!';
    final encodedMessage = Uri.encodeComponent(message);
    final url = Uri.parse('whatsapp://send?text=$encodedMessage');

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      // Fallback to generic share or web
      final webUrl = Uri.parse('https://wa.me/?text=$encodedMessage');
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    }
  }

  /// Launches Telegram with a pre-filled reminder message.
  static Future<void> sendTelegramReminder(Debtor debtor, String description) async {
    final message = 'Hi ${debtor.name}, reminder for MYR ${CurrencyConverter.format(debtor.amount)} ($description).';
    final encodedMessage = Uri.encodeComponent(message);
    final url = Uri.parse('https://t.me/share/url?url=&text=$encodedMessage');

    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}
