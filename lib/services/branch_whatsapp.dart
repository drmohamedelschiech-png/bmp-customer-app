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
