import '../../core/launch.dart';
import '../../core/support.dart';
import '../../core/ui.dart';

/// The privacy notice and the terms of use.
///
/// The wording describes what this version of the app actually does. It has
/// not been reviewed by a lawyer and names no legal entity yet, and says so
/// on screen until both are done.
enum LegalDoc {
  privacy('গোপনীয়তা নীতি', _privacy),
  terms('ব্যবহারের শর্ত', _terms);

  const LegalDoc(this.title, this.sections);
  final String title;
  final List<(String, List<String>)> sections;
}

const _privacy = <(String, List<String>)>[
  (
    'অ্যাপ কী কী তথ্য রাখে',
    [
      'আপনার দোকানের নাম, মালিকের নাম, মোবাইল নম্বর ও ঠিকানা।',
      'কাস্টমার ও ডিলারের নাম, মোবাইল নম্বর, ঠিকানা এবং তাদের বাকি-দেনার হিসাব।',
      'পণ্যের তালিকা, দাম, স্টক, বিক্রি, কেনা ও দোকানের খরচ।',
      'কর্মচারীর নাম, মোবাইল নম্বর ও কে কী কাজ করতে পারবে।',
      'অ্যাপের পিন। পিন সরাসরি লেখা থাকে না, বদলে নেওয়া রূপে রাখা হয়।',
    ],
  ),
  (
    'তথ্য কোথায় থাকে',
    [
      'সব তথ্য শুধু আপনার এই ফোনে থাকে।',
      'এই সংস্করণ কোনো তথ্য আমাদের কাছে বা কোনো সার্ভারে পাঠায় না। অ্যাপটি ইন্টারনেট ব্যবহারের অনুমতিও নেয় না।',
      'আমরা আপনার হিসাব দেখতে পাই না।',
    ],
  ),
  (
    'কখন তথ্য ফোনের বাইরে যায়',
    [
      'আপনি তাগাদা বা রশিদ পাঠালে লেখাটি আপনার ফোনের এসএমএস বা হোয়াটসঅ্যাপ অ্যাপে যায়। এরপর তা ওই অ্যাপের নিয়মে চলে।',
      'আপনি ব্যাকআপ ফাইল সেভ করলে পুরো হিসাব একটি ফাইলে যায়। ফাইলে পাসওয়ার্ড নেই; ফাইলটি যার হাতে যাবে সে পড়তে পারবে। তাই নিরাপদ জায়গায় রাখুন।',
      'আপনি রশিদ প্রিন্ট করলে বা পিডিএফ শেয়ার করলে।',
      'আপনার ফোনে অ্যান্ড্রয়েডের নিজস্ব ব্যাকআপ চালু থাকলে অ্যাপের তথ্যের কপি আপনার গুগল অ্যাকাউন্টে জমা হতে পারে। এটি ফোনের সেটিংস থেকে আপনি নিয়ন্ত্রণ করেন।',
      'আপনি নিজে "সমস্যার রিপোর্ট" পাঠালে। রিপোর্টে সমস্যার সময় ও কোডের জায়গা থাকে; কাস্টমারের নাম বা টাকার হিসাব থাকে না।',
    ],
  ),
  (
    'লগইন',
    [
      'এই সংস্করণে মোবাইল নম্বর যাচাই পরীক্ষামূলক; আসল এসএমএস পাঠানো হয় না। আপনার নম্বরটি শুধু এই ফোনে রাখা হয়।',
    ],
  ),
  (
    'আপনার হাতে যা আছে',
    [
      'যেকোনো কাস্টমার, ডিলার, পণ্য বা লেনদেন আপনি মুছতে পারেন।',
      '"ডাটা ও ব্যাকআপ" থেকে সব হিসাব একবারে মুছে ফেলা যায়।',
      'অ্যাপ মুছে ফেললে ফোনে থাকা হিসাবও মুছে যায়।',
    ],
  ),
  (
    'আপনার দায়িত্ব',
    [
      'কাস্টমারদের নাম ও নম্বর আপনি নিজে রাখছেন, তাই সেগুলো সাবধানে রাখা আপনার দায়িত্ব।',
      'ফোনে স্ক্রিন লক ও অ্যাপে পিন ব্যবহার করুন। কর্মচারীকে আলাদা পিন দিন।',
    ],
  ),
  (
    'নীতি বদলালে',
    [
      'ভবিষ্যতে অনলাইন ব্যাকআপ বা অন্য কোনো সুবিধায় তথ্য ফোনের বাইরে গেলে এই পাতা হালনাগাদ করা হবে।',
    ],
  ),
];

const _terms = <(String, List<String>)>[
  (
    'অ্যাপটি কী',
    [
      'এটি দোকানের বেচাকেনা, বাকি ও স্টকের হিসাব লিখে রাখার একটি খাতা।',
      'এটি ব্যাংক বা পেমেন্ট সেবা নয়। অ্যাপ কোনো টাকা লেনদেন করে না।',
    ],
  ),
  (
    'হিসাব কার',
    [
      'আপনি যা লেখেন, অ্যাপ তা-ই যোগ-বিয়োগ করে দেখায়। ভুল লিখলে হিসাবও ভুল হবে।',
      'রিপোর্টের লাভ আনুমানিক: মোট বিক্রি থেকে পণ্য কেনা ও খরচ বাদ দিয়ে।',
      'কর বা সরকারি কাজে হিসাব ব্যবহারের আগে নিজে মিলিয়ে নিন।',
    ],
  ),
  (
    'হিসাব হারানোর ঝুঁকি',
    [
      'হিসাব শুধু এই ফোনে থাকে। ফোন হারালে, নষ্ট হলে বা অ্যাপ মুছে ফেললে ব্যাকআপ ফাইল ছাড়া হিসাব ফেরত আনা যাবে না।',
      'নিয়মিত ব্যাকআপ ফাইল সেভ করে ফোনের বাইরে রাখুন।',
    ],
  ),
  (
    'তাগাদা ও বার্তা',
    [
      'তাগাদা ও রশিদ আপনার নিজের এসএমএস বা হোয়াটসঅ্যাপ থেকে যায়। পাঠানোর খরচ ও কাকে কী পাঠাচ্ছেন তার দায়িত্ব আপনার।',
    ],
  ),
  (
    'পিন ও কর্মচারী',
    [
      'মালিকের পিন গোপন রাখুন। কর্মচারীকে যে অনুমতি দেবেন, সে সেই কাজগুলো করতে পারবে।',
    ],
  ),
  ('খরচ', ['এই সংস্করণ ব্যবহারে কোনো টাকা লাগে না।']),
  (
    'পরীক্ষামূলক সংস্করণ',
    [
      'অ্যাপটি এখনও পরীক্ষামূলক পর্যায়ে আছে; ভুলত্রুটি থাকতে পারে। সমস্যা হলে "সাহায্য" পাতা থেকে জানান।',
    ],
  ),
];

class LegalScreen extends StatelessWidget {
  const LegalScreen(this.doc, {super.key});
  final LegalDoc doc;

  @override
  Widget build(BuildContext context) {
    final phone = supportPhone;
    return Scaffold(
      appBar: AppBar(title: Text(doc.title)),
      body: PageList(
        children: [
          const ToneBanner(
            icon: Icons.edit_note,
            text: 'খসড়া। এই লেখা এখনও আইনজীবী দেখেননি এবং দায়িত্বশীল প্রতিষ্ঠানের নাম যোগ হয়নি। চূড়ান্ত হলে এখানে বদলে যাবে।',
          ),
          for (final (heading, lines) in doc.sections) ...[
            SectionHeader(heading),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, line) in lines.indexed)
                    Padding(
                      padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 9, right: 10),
                            child: Icon(
                              Icons.circle,
                              size: 6,
                              color: AppColors.muted,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              line,
                              style: const TextStyle(fontSize: 15, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SectionHeader('যোগাযোগ'),
          AppCard(
            child: phone == null
                ? const Text(
                    'যোগাযোগের নম্বর ও ঠিকানা চূড়ান্ত হলে এখানে যোগ হবে।',
                    style: AppText.muted,
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Text(
                          prettyPhone(phone),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () => callPhone(context, phone),
                        icon: const Icon(Icons.call_outlined),
                        label: const Text('ফোন করুন'),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
