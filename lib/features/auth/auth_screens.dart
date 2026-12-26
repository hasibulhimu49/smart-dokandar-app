import 'dart:async';

import 'package:flutter/services.dart';

import '../../core/ui.dart';
import '../../data/repositories.dart';

const appName = 'স্মার্ট দোকানদার';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.subtitle = 'আপনার বিশ্বস্ত ডিজিটাল খাতা'});
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.asset(
            'assets/images/logo.png',
            width: 120,
            height: 120,
            fit: BoxFit.cover,
            cacheWidth: 360,
            semanticLabel: 'স্মার্ট দোকানদার লোগো',
            errorBuilder: (_, _, _) =>
                const IconBadge(Icons.storefront, size: 120),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          appName,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        Text(subtitle, style: const TextStyle(color: AppColors.muted)),
      ],
    );
  }
}

/// Shown while the saved ledger is being read, and if reading fails.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.error, this.onRetry});
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandHeader(subtitle: 'স্মার্ট হিসাব, সফল ব্যবসা'),
              const SizedBox(height: 32),
              if (error == null)
                const CircularProgressIndicator()
              else ...[
                ToneBanner(
                  tone: Tone.red,
                  icon: Icons.error_outline,
                  text: error is LedgerUnreadable
                      ? 'সেভ করা খাতা পড়া যায়নি। পুরনো ফাইলের একটি কপি ফোনে রেখে দেওয়া হয়েছে। আবার চেষ্টা করলে খালি খাতা খুলবে।'
                      : 'খাতা খোলা যায়নি। আবার চেষ্টা করুন।',
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('আবার চেষ্টা করুন'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final phone = normalizePhone(_phone.text)!;
    setState(() => _busy = true);
    try {
      final challenge = await ref
          .read(sessionProvider.notifier)
          .requestOtp(phone);
      if (mounted) context.push('/otp', extra: challenge);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'কোড পাঠানো যায়নি। আবার চেষ্টা করুন।', error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BrandHeader(),
                    const SizedBox(height: 36),
                    const Text(
                      'লগইন বা শুরু করুন',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text(
                      'আপনার ১১ ডিজিটের মোবাইল নম্বর দিন',
                      style: TextStyle(color: AppColors.muted),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9০-৯+\- ]'),
                        ),
                        LengthLimitingTextInputFormatter(16),
                      ],
                      validator: phoneValidator,
                      onFieldSubmitted: (_) => _submit(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                      decoration: const InputDecoration(
                        hintText: '01XXXXXXXXX',
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(left: 14, right: 10),
                          child: Text(
                            '+৮৮',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        prefixIconConstraints: BoxConstraints(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text('ওটিপি কোড পাঠান'),
                    ),
                    const SizedBox(height: 20),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'কোনো পাসওয়ার্ড লাগবে না • সম্পূর্ণ ফ্রি',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => context.push('/privacy'),
                          child: const Text('গোপনীয়তা নীতি'),
                        ),
                        TextButton(
                          onPressed: () => context.push('/terms'),
                          child: const Text('ব্যবহারের শর্ত'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.challenge});
  final OtpChallenge challenge;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _wait = 60;
  final _code = TextEditingController();
  late OtpChallenge _challenge = widget.challenge;
  Timer? _timer;
  int _left = _wait;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _left = _wait);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) t.cancel();
      if (mounted) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    final code = en(_code.text.trim());
    if (code.length != 4) {
      setState(() => _error = '৪ সংখ্যার কোড লিখুন');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // On success the router moves on by itself.
      await ref
          .read(sessionProvider.notifier)
          .verifyOtp(_challenge.phone, code);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'যাচাই করা যায়নি। আবার চেষ্টা করুন।');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    try {
      final c = await ref
          .read(sessionProvider.notifier)
          .requestOtp(_challenge.phone);
      if (!mounted) return;
      setState(() => _challenge = c);
      _startTimer();
      showSnack(context, 'নতুন কোড তৈরি হয়েছে');
    } catch (_) {
      if (mounted) showSnack(context, 'কোড পাঠানো যায়নি', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = _challenge.demoCode;
    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: AppBar(title: const Text('কোড যাচাই')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'লগইন নিশ্চিত করুন',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${prettyPhone(_challenge.phone)} নম্বরের জন্য ৪ সংখ্যার কোড লিখুন',
                    style: const TextStyle(color: AppColors.muted),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('নম্বর বদলান'),
                    ),
                  ),
                  if (demo != null) ...[
                    ToneBanner(
                      tone: Tone.blue,
                      icon: Icons.science_outlined,
                      text:
                          'ডেমো মোড: এখনো এসএমএস সার্ভার যুক্ত হয়নি, তাই কোনো এসএমএস পাঠানো হয়নি। কোড: $demo',
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextField(
                    controller: _code,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 4,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]')),
                    ],
                    onChanged: (v) {
                      if (_error != null) setState(() => _error = null);
                      if (v.length == 4) _verify();
                    },
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 18,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '••••',
                      errorText: _error,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _verify,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : const Text('কোড নিশ্চিত করুন'),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: _left > 0
                        ? Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              '${bn(_left)} সেকেন্ড পর আবার কোড চাইতে পারবেন',
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          )
                        : TextButton(
                            onPressed: _resend,
                            child: const Text('আবার কোড পাঠান'),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shop profile form, used for first-time setup and for editing later.
class ShopFormScreen extends ConsumerStatefulWidget {
  const ShopFormScreen({super.key, this.setup = false});

  /// True during onboarding, false when opened from settings.
  final bool setup;

  @override
  ConsumerState<ShopFormScreen> createState() => _ShopFormScreenState();
}

class _ShopFormScreenState extends ConsumerState<ShopFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _owner;
  late final TextEditingController _address;
  late String _type;
  bool _sample = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final shop = ref.read(ledgerProvider).shop;
    _name = TextEditingController(text: shop?.name);
    _owner = TextEditingController(text: shop?.owner);
    _address = TextEditingController(text: shop?.address);
    _type = shop?.type ?? shopTypes.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _owner.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final ledger = ref.read(ledgerProvider.notifier);
    final shop = Shop(
      name: _name.text.trim(),
      owner: _owner.text.trim(),
      phone: ref.read(sessionProvider).phone ?? '',
      type: _type,
      address: _address.text.trim(),
    );
    if (widget.setup) {
      // The router leaves this screen once the shop exists.
      await ledger.setupShop(shop, sampleData: _sample);
    } else {
      await ledger.updateShop(shop);
      if (mounted) {
        showSnack(context, 'দোকানের তথ্য সেভ হয়েছে');
        context.pop();
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(sessionProvider).phone ?? '';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.setup,
        titleSpacing: widget.setup ? 16 : 4,
        title: Text(widget.setup ? 'দোকান সেটআপ' : 'দোকানের তথ্য'),
        actions: [
          if (widget.setup)
            TextButton(
              onPressed: () => ref.read(sessionProvider.notifier).signOut(),
              child: const Text('লগআউট'),
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: PageList(
          children: [
            if (widget.setup) ...[
              const Text(
                'আপনার দোকানের তথ্য দিন',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const Text(
                'একবার দিলেই হবে। মাত্র ১ মিনিট সময় লাগবে।',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 18),
            ],
            Labeled(
              'দোকানের নাম',
              required: true,
              child: TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                validator: (v) => requiredText(v, message: 'দোকানের নাম লিখুন'),
                decoration: const InputDecoration(
                  hintText: 'যেমন: ভাই ভাই স্টোর',
                ),
              ),
            ),
            Labeled(
              'মালিকের নাম',
              required: true,
              child: TextFormField(
                controller: _owner,
                textInputAction: TextInputAction.next,
                validator: (v) => requiredText(v, message: 'মালিকের নাম লিখুন'),
                decoration: const InputDecoration(
                  hintText: 'আপনার সম্পূর্ণ নাম',
                ),
              ),
            ),
            Labeled(
              'মোবাইল নম্বর',
              child: InputDecorator(
                decoration: const InputDecoration(fillColor: AppColors.section),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        prettyPhone(phone),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const StatusChip('যাচাইকৃত', icon: Icons.check),
                  ],
                ),
              ),
            ),
            Labeled(
              'দোকানের ধরন',
              required: true,
              child: ChoiceChips<String>(
                wrap: true,
                options: [for (final t in shopTypes) (t, t)],
                selected: _type,
                onSelected: (v) => setState(() => _type = v),
              ),
            ),
            Labeled(
              'ঠিকানা / বাজার',
              hint: '(ঐচ্ছিক)',
              child: TextFormField(
                controller: _address,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'যেমন: চকবাজার রোড, ঢাকা',
                ),
              ),
            ),
            if (widget.setup)
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'নমুনা হিসাব দিয়ে শুরু করুন',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'কয়েকটি নমুনা পণ্য, কাস্টমার ও লেনদেন যোগ হবে। পরে সেটিংস থেকে মুছে ফেলা যাবে।',
                            style: AppText.muted,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _sample,
                      onChanged: (v) => setState(() => _sample = v),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(widget.setup ? 'দোকান চালু করুন' : 'সেভ করুন'),
        ),
      ),
    );
  }
}

/// Asks for the app PIN before showing any figures.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pin = TextEditingController();
  String? _error;
  final _focus = FocusNode();
  Timer? _tick;
  Duration _wait = Duration.zero;

  @override
  void initState() {
    super.initState();
    _refreshWait();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Re-reads the remaining wait and keeps a one-second countdown running
  /// for as long as there is one.
  void _refreshWait() {
    final wait = ref.read(sessionProvider.notifier).lockWait();
    if (wait > Duration.zero) {
      _tick ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => _refreshWait(),
      );
    } else {
      _tick?.cancel();
      _tick = null;
    }
    if (!mounted || wait == _wait) return;
    final ended = wait == Duration.zero;
    setState(() => _wait = wait);
    if (ended) {
      // The field lost focus while it was switched off; give it back once
      // it can be typed in again.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  String get _waitText {
    final s = _wait.inSeconds + 1;
    return s >= 60
        ? 'অনেকবার ভুল পিন দেওয়া হয়েছে। ${bn((s / 60).ceil())} মিনিট পর আবার চেষ্টা করুন।'
        : 'অনেকবার ভুল পিন দেওয়া হয়েছে। ${bn(s)} সেকেন্ড পর আবার চেষ্টা করুন।';
  }

  void _submit() {
    final ok = ref.read(sessionProvider.notifier).unlock(en(_pin.text));
    if (!ok) {
      _pin.clear();
      _refreshWait();
      setState(() => _error = 'পিন সঠিক নয়');
    }
  }

  Future<void> _forgot() async {
    final yes = await confirmDialog(
      context,
      title: 'পিন ভুলে গেছেন?',
      message: 'লগআউট করে মোবাইল নম্বর ও কোড দিয়ে আবার ঢুকুন। আপনার হিসাব মুছবে না। ঢোকার পর সেটিংস থেকে নতুন পিন দিন।',
      confirmLabel: 'লগআউট করুন',
    );
    if (yes) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.card,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: IconBadge(Icons.lock_outline, size: 72)),
                  const SizedBox(height: 16),
                  const Text(
                    'পিন দিয়ে খাতা খুলুন',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _pin,
                    focusNode: _focus,
                    autofocus: true,
                    enabled: _wait == Duration.zero,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 4,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]')),
                    ],
                    onChanged: (v) {
                      if (_error != null) setState(() => _error = null);
                      if (v.length == 4) _submit();
                    },
                    style: const TextStyle(fontSize: 30, letterSpacing: 16),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '••••',
                      errorText: _wait == Duration.zero ? _error : null,
                    ),
                  ),
                  if (_wait > Duration.zero) ...[
                    const SizedBox(height: 12),
                    ToneBanner(
                      tone: Tone.red,
                      icon: Icons.timer_outlined,
                      text: _waitText,
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _forgot,
                    child: const Text('পিন ভুলে গেছেন?'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
