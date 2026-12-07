import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../core/launch.dart';
import '../../core/ui.dart';

/// Plain-text receipt for sharing through SMS, WhatsApp or the clipboard.
String receiptText(LedgerData d, Txn t) {
  final shop = d.shop;
  final b = StringBuffer()..writeln(shop?.name ?? '');
  if (d.settings.receiptShowAddress && (shop?.address ?? '').isNotEmpty) {
    b.writeln(shop!.address);
  }
  if (d.settings.receiptShowPhone && (shop?.phone ?? '').isNotEmpty) {
    b.writeln('মোবাইল: ${prettyPhone(shop!.phone)}');
  }
  b.writeln('—');
  b.writeln(
    '${t.type.label}${t.memoNo != null ? ' • মেমো #${bn(t.memoNo!)}' : ''}',
  );
  b.writeln('${bnDate(t.date)}, ${bnTime(t.date)}');
  if (t.partyName != null) b.writeln(t.partyName);
  if (t.isQuickSale && t.note.isNotEmpty) b.writeln(t.note);
  for (final i in t.items) {
    b.writeln(
      '${i.name}: ${qty(i.qty)} ${i.unit} × ${taka(i.price)} = ${taka(i.total)}',
    );
  }
  if (t.items.isNotEmpty || t.isQuickSale) {
    b.writeln('মোট বিল: ${taka(t.total)}');
    b.writeln('নগদ: ${taka(t.paid)}');
    if (t.due > 0) b.writeln('বাকি: ${taka(t.due)}');
  } else {
    b.writeln('টাকা: ${taka(t.total)}');
  }
  if (t.partyId != null && d.customer(t.partyId) != null) {
    b.writeln('বর্তমান মোট বাকি: ${taka(d.partyDue(t.partyId!))}');
  }
  if (t.type == TxnType.sale && d.settings.receiptFooter.isNotEmpty) {
    b.writeln(d.settings.receiptFooter);
  }
  return b.toString().trim();
}

/// A single ledger entry laid out as a receipt.
class TxnDetailScreen extends ConsumerStatefulWidget {
  const TxnDetailScreen({super.key, required this.id, this.justDone = false});
  final String id;

  /// True right after the entry was created, to show the success state.
  final bool justDone;

  @override
  ConsumerState<TxnDetailScreen> createState() => _TxnDetailScreenState();
}

class _TxnDetailScreenState extends ConsumerState<TxnDetailScreen>
    with SubmitOnce {
  final _receiptKey = GlobalKey();
  String get id => widget.id;
  bool get justDone => widget.justDone;

  /// The receipt card exactly as drawn on screen, as a one-page PDF. Drawing
  /// it as a picture keeps Bangla letters joined correctly.
  Future<Uint8List> _receiptPdf() async {
    final box =
        _receiptKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await box.toImage(pixelRatio: 3);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    image.dispose();
    const width = 80 * PdfPageFormat.mm;
    const margin = 4 * PdfPageFormat.mm;
    final height = (width - 2 * margin) * box.size.height / box.size.width;
    final doc = pw.Document()
      ..addPage(
        pw.Page(
          pageFormat: PdfPageFormat(
            width,
            height + 2 * margin,
            marginAll: margin,
          ),
          build: (_) => pw.Image(pw.MemoryImage(png.buffer.asUint8List())),
        ),
      );
    return doc.save();
  }

  Future<void> _output(Txn t, {required bool print}) async {
    final name = 'receipt-${t.memoNo ?? t.id}';
    try {
      final pdf = await _receiptPdf();
      if (print) {
        await Printing.layoutPdf(onLayout: (_) => pdf, name: name);
      } else {
        await Printing.sharePdf(bytes: pdf, filename: '$name.pdf');
      }
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          print ? 'প্রিন্ট করা যায়নি' : 'পিডিএফ তৈরি করা যায়নি',
          error: true,
        );
      }
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Txn t) async {
    final yes = await confirmDialog(
      context,
      title: 'এই লেনদেন মুছবেন?',
      message: 'টাকা, বাকি ও স্টকের হিসাব এই লেনদেনের আগের অবস্থায় ফিরে যাবে। এটি আর ফেরানো যাবে না।',
      confirmLabel: 'মুছে ফেলুন',
      destructive: true,
    );
    if (!yes || !context.mounted) return;
    final ok = await guard(
      context,
      () => ref.read(ledgerProvider.notifier).deleteTxn(t.id),
      success: 'লেনদেন মুছে ফেলা হয়েছে',
    );
    if (ok && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final t = d.txn(id);
    if (t == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'লেনদেনটি পাওয়া যায়নি',
            message: 'এটি হয়তো মুছে ফেলা হয়েছে।',
          ),
        ),
      );
    }
    final shop = d.shop;
    final customer = d.customer(t.partyId);
    final supplier = d.supplier(t.partyId);
    final party = customer ?? supplier;
    final isTrade = t.type == TxnType.sale || t.type == TxnType.purchase;
    final text = receiptText(d, t);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.type == TxnType.sale ? 'বিক্রির রশিদ' : t.type.label),
        actions: [
          if (ref.watch(accessProvider).can(Permission.delete))
            PopupMenuButton<String>(
              onSelected: (_) => _delete(context, ref, t),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('লেনদেন মুছুন')),
              ],
            ),
        ],
      ),
      body: PageList(
        children: [
          if (justDone) ...[
            ToneBanner(
              tone: Tone.green,
              icon: Icons.check_circle,
              text: t.type == TxnType.sale
                  ? 'বিক্রি সম্পন্ন ও খাতায় যুক্ত হয়েছে'
                  : 'চালান খাতায় যুক্ত হয়েছে, স্টক বেড়েছে',
            ),
            const SizedBox(height: 12),
          ],
          RepaintBoundary(
            key: _receiptKey,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    shop?.name ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (d.settings.receiptShowAddress &&
                      (shop?.address ?? '').isNotEmpty)
                    Text(
                      shop!.address,
                      textAlign: TextAlign.center,
                      style: AppText.muted,
                    ),
                  if (d.settings.receiptShowPhone &&
                      (shop?.phone ?? '').isNotEmpty)
                    Text(
                      prettyPhone(shop!.phone),
                      textAlign: TextAlign.center,
                      style: AppText.muted,
                    ),
                  const Divider(height: 24),
                  InfoRow('ধরন', t.type.label),
                  if (t.memoNo != null)
                    InfoRow('মেমো নম্বর', '#${bn(t.memoNo!)}'),
                  InfoRow(
                    'তারিখ ও সময়',
                    '${bnDate(t.date)}, ${bnTime(t.date)}',
                  ),
                  if (t.category != null) InfoRow('খরচের খাত', t.category!),
                  if (t.type == TxnType.sale || t.partyName != null)
                    InfoRow(
                      supplier != null || t.type == TxnType.purchase
                          ? 'পাইকার'
                          : 'কাস্টমার',
                      t.partyName ?? 'নগদ খদ্দের',
                    ),
                  if (t.paid > 0) InfoRow('মাধ্যম', t.method.label),
                  if (t.note.isNotEmpty) InfoRow('নোট', t.note),
                  if (t.items.isNotEmpty) ...[
                    const Divider(height: 24),
                    for (final i in t.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    i.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${qty(i.qty)} ${i.unit} × ${taka(i.price)}',
                                    style: AppText.muted,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Trailing(
                              children: [
                                Figure(taka(i.total), style: AppText.money),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                  const Divider(height: 24),
                  if (isTrade) ...[
                    InfoRow('মোট বিল', taka(t.total), bold: true),
                    InfoRow(
                      t.type == TxnType.sale ? 'নগদ পেয়েছি' : 'টাকা দিয়েছি',
                      taka(t.paid),
                      valueColor: AppColors.primaryDark,
                    ),
                    InfoRow(
                      t.type == TxnType.sale ? 'বাকি রইল' : 'দেনা যুক্ত',
                      taka(t.due),
                      valueColor: t.due > 0
                          ? (t.type == TxnType.sale
                                ? AppColors.amber
                                : AppColors.red)
                          : null,
                    ),
                  ] else
                    InfoRow('টাকার পরিমাণ', taka(t.total), bold: true),
                  if (customer != null)
                    InfoRow('বর্তমান মোট বাকি', taka(d.partyDue(customer.id))),
                  if (t.type == TxnType.sale &&
                      d.settings.receiptFooter.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      d.settings.receiptFooter,
                      textAlign: TextAlign.center,
                      style: AppText.muted,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (party != null) ...[
            const SizedBox(height: 8),
            ToneBanner(
              tone: customer != null ? Tone.amber : Tone.red,
              icon: Icons.account_balance_wallet_outlined,
              text: customer != null
                  ? '${party.name}-এর বর্তমান মোট বাকি ${taka(d.partyDue(party.id))}'
                  : '${party.name}-কে এখন মোট দিতে হবে ${taka(d.partyDue(party.id))}',
              trailing: TextButton(
                onPressed: () => context.push(
                  '${customer != null ? '/customers' : '/suppliers'}/${party.id}',
                ),
                child: const Text('খাতা'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => once(() => _output(t, print: true)),
                  icon: const Icon(Icons.print_outlined),
                  label: const FittedBox(child: Text('প্রিন্ট')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => once(() => _output(t, print: false)),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const FittedBox(child: Text('পিডিএফ')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (party != null && party.phone.isNotEmpty) ...[
            FilledButton.icon(
              onPressed: () => openWhatsApp(context, party.phone, text),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('হোয়াটসঅ্যাপে রশিদ পাঠান'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => openSms(context, party.phone, text),
              icon: const Icon(Icons.sms_outlined),
              label: const Text('এসএমএসে রশিদ পাঠান'),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: () => copyText(context, text),
            icon: const Icon(Icons.copy),
            label: const Text('রশিদ কপি করুন'),
          ),
          if (justDone) ...[
            const SizedBox(height: 10),
            if (t.type == TxnType.sale)
              FilledButton.icon(
                onPressed: () => context.pushReplacement('/sale'),
                icon: const Icon(Icons.add),
                label: const Text('নতুন বিক্রি শুরু করুন'),
              ),
            TextButton(
              onPressed: () => context.go('/home'),
              child: const Text('হোমে ফিরে যান'),
            ),
          ],
        ],
      ),
    );
  }
}
