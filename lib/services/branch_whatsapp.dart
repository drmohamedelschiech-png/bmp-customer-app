import 'package:url_launcher/url_launcher.dart';

/// WhatsApp numbers of the two BMP branches, as used on the customer
/// service card in «حسابي».
const Map<String, String> bmpBranchWhatsApp = {
  'خسرو': '201055595481',
  'حيدر': '201550080997',
};

String bmpBranchNumber(String branch) =>
    bmpBranchWhatsApp[branch] ?? bmpBranchWhatsApp['خسرو']!;

Uri bmpWhatsAppUri(String branch, String text) => Uri.parse(
      'https://wa.me/${bmpBranchNumber(branch)}'
      '?text=${Uri.encodeComponent(text)}',
    );

/// Opens WhatsApp on the branch number with [text] prefilled.
///
/// The app scheme is tried first so the message lands inside WhatsApp
/// itself; the wa.me link is the fallback, which Android can hand to the
/// app or to a browser. Returns false only when neither opens, so callers
/// can say so instead of pretending the message went.
///
/// Every WhatsApp button in the app goes through here.
Future<bool> bmpOpenWhatsApp(String branch, String text) async {
  final number = bmpBranchNumber(branch);
  final candidates = <Uri>[
    Uri.parse(
      'whatsapp://send?phone=$number'
      '&text=${Uri.encodeComponent(text)}',
    ),
    bmpWhatsAppUri(branch, text),
  ];
  for (final uri in candidates) {
    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (opened) return true;
    } catch (_) {
      // Try the next form.
    }
  }
  return false;
}
