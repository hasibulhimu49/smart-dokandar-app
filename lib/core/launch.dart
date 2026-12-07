/// Hands messages and calls over to the phone's own apps.
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'widgets/feedback.dart';

Future<void> _open(BuildContext context, Uri uri, String failMessage) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) showSnack(context, failMessage, error: true);
}

/// Opens the SMS app with [body] typed in. The user still presses send.
Future<void> openSms(BuildContext context, String phone, String body) => _open(
  context,
  Uri.parse('sms:$phone?body=${Uri.encodeComponent(body)}'),
  'এসএমএস অ্যাপ খোলা যায়নি',
);

/// Opens a WhatsApp chat with [text] typed in. [phone] is 11 local digits.
Future<void> openWhatsApp(BuildContext context, String phone, String text) =>
    _open(
      context,
      Uri.parse('https://wa.me/88$phone?text=${Uri.encodeComponent(text)}'),
      'হোয়াটসঅ্যাপ খোলা যায়নি',
    );

Future<void> callPhone(BuildContext context, String phone) =>
    _open(context, Uri.parse('tel:$phone'), 'ফোন অ্যাপ খোলা যায়নি');

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showSnack(context, 'লেখাটি কপি হয়েছে');
}
