import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/auth.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// A square, black-and-white text field.
InputDecoration vInput(String label, {String? hint, Widget? suffix}) =>
    InputDecoration(
      labelText: label.toUpperCase(),
      hintText: hint,
      suffixIcon: suffix,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      labelStyle: mono(size: 12, color: kMute),
      floatingLabelStyle: mono(size: 12, color: kBlack, weight: FontWeight.w700),
      hintStyle: const TextStyle(color: kDim, fontSize: 14),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: kBlack),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: kBlack),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: kBlack, width: 2),
      ),
    );

/// Makes sure the shopper is signed in, asking them to sign in or create an
/// account if not. True once they are.
Future<bool> requireSignIn(BuildContext context, {String? reason}) async {
  if (auth.signedIn) return true;
  await showAuthDialog(context, reason: reason);
  return auth.signedIn;
}

/// The sign-in / create-account window.
Future<void> showAuthDialog(
  BuildContext context, {
  String? reason,
  bool createFirst = false,
}) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (context, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
    pageBuilder: (context, _, _) => Center(
      child: _AuthCard(reason: reason, createFirst: createFirst),
    ),
  );
  // Just signed in and we do not know her size yet: ask, with a way to skip.
  if (auth.signedIn && auth.profile.shouldAsk && context.mounted) {
    await showMeasureDialog(context);
  }
}

/// A card in the middle of the screen: white, square, with a black border.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kWhite,
      shape: const RoundedRectangleBorder(side: BorderSide(color: kBlack)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: MediaQuery.sizeOf(context).height - 32,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: child,
        ),
      ),
    );
  }
}

class _AuthCard extends StatefulWidget {
  const _AuthCard({this.reason, this.createFirst = false});

  final String? reason;
  final bool createFirst;

  @override
  State<_AuthCard> createState() => _AuthCardState();
}

class _AuthCardState extends State<_AuthCard> {
  late bool _create = widget.createFirst;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _show = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final err = _create
        ? auth.signUp(
            name: _name.text,
            email: _email.text,
            password: _password.text,
          )
        : auth.signIn(email: _email.text, password: _password.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _Card(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _create ? 'CREATE ACCOUNT' : 'SIGN IN',
                    style: mono(weight: FontWeight.w700),
                  ),
                  Hoverable(
                    onTap: () => Navigator.of(context).pop(),
                    semanticLabel: 'Close',
                    builder: (_, active) => Text(
                      'CLOSE ✕',
                      style: mono(weight: FontWeight.w600).copyWith(
                        decoration: TextDecoration.underline,
                        decorationThickness: active ? 2 : 1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _create ? 'JOIN VANGYO.' : 'WELCOME BACK.',
                style: display(38, spacing: -0.04),
              ),
              const SizedBox(height: 10),
              Text(
                widget.reason ??
                    'Sign in to add dresses to your cart and see how they fit you.',
                style: const TextStyle(color: kMute, fontSize: 14, height: 1.45),
              ),
              const SizedBox(height: 22),
              if (_create) ...[
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: vInput('Your name'),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: vInput('Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: !_show,
                textInputAction: TextInputAction.done,
                autofillHints: [
                  _create ? AutofillHints.newPassword : AutofillHints.password,
                ],
                onSubmitted: (_) => _submit(),
                decoration: vInput(
                  'Password',
                  hint: _create ? 'At least 6 characters' : null,
                  suffix: Hoverable(
                    onTap: () => setState(() => _show = !_show),
                    semanticLabel: _show ? 'Hide password' : 'Show password',
                    focusable: false,
                    builder: (_, _) => Icon(
                      _show ? Icons.visibility_off : Icons.visibility,
                      size: 20,
                      color: kBlack,
                    ),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: kSoft,
                    border: Border.all(color: kBlack),
                  ),
                  child: Text(
                    _error!.toUpperCase(),
                    style: mono(size: 11, weight: FontWeight.w700, spacing: 0.06),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              VButton(
                label: _create ? 'Create account' : 'Sign in',
                onTap: _submit,
              ),
              const SizedBox(height: 16),
              Center(
                child: Hoverable(
                  onTap: () => setState(() {
                    _create = !_create;
                    _error = null;
                  }),
                  semanticLabel: _create
                      ? 'I already have an account'
                      : 'Create an account',
                  builder: (_, active) => Text(
                    (_create
                            ? 'I already have an account'
                            : 'New here? Create an account')
                        .toUpperCase(),
                    style: mono(weight: FontWeight.w600).copyWith(
                      decoration: TextDecoration.underline,
                      decorationThickness: active ? 2 : 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'YOUR ACCOUNT IS SAVED ON THIS DEVICE ONLY. YOUR PASSWORD IS NEVER KEPT AS YOU TYPED IT.',
                textAlign: TextAlign.center,
                style: mono(size: 9, color: kMute, spacing: 0.06),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────── The account window ─────────

/// Opens the account window: the sign-in window if nobody is signed in, else
/// the shopper's details, with a way to change their fit details and sign out.
Future<void> showAccountSheet(BuildContext context) async {
  if (!auth.signedIn) return showAuthDialog(context);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (context, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
    pageBuilder: (context, _, _) =>
        const Center(child: Padding(padding: EdgeInsets.all(16), child: _AccountCard())),
  );
}

class _AccountCard extends StatelessWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final u = auth.user;
        if (u == null) return const SizedBox.shrink();
        final p = u.profile;
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('MY ACCOUNT', style: mono(weight: FontWeight.w700)),
                  Hoverable(
                    onTap: () => Navigator.of(context).pop(),
                    semanticLabel: 'Close',
                    builder: (_, active) => Text(
                      'CLOSE ✕',
                      style: mono(weight: FontWeight.w600).copyWith(
                        decoration: TextDecoration.underline,
                        decorationThickness: active ? 2 : 1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(u.name.toUpperCase(), style: display(34, spacing: -0.03)),
              const SizedBox(height: 6),
              Text(u.email, style: const TextStyle(color: kMute, fontSize: 14)),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kSoft,
                  border: Border.all(color: kBlack),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MY SIZE',
                      style: mono(size: 11, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      p.hasBody
                          ? '${p.heightCm!.round()} CM · ${p.weightKg!.round()} KG'
                          : 'NOT ADDED YET',
                      style: mono(size: 11, color: kMute, spacing: 0.06),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              VButton(
                label: p.hasBody ? 'Change height & weight' : 'Add height & weight',
                onTap: () {
                  Navigator.of(context).pop();
                  showMeasureDialog(context, canSkip: false);
                },
              ),
              const SizedBox(height: 10),
              VButton(
                label: 'Sign out',
                inverted: true,
                onTap: () {
                  auth.signOut();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}


// ───────── Height and weight ─────────

/// Asks for her height and weight, so dresses can be matched to her. With
/// [canSkip] there is a "Skip for now" that she is not asked again after.
/// Resolves to true if she saved her details.
Future<bool> showMeasureDialog(
  BuildContext context, {
  bool canSkip = true,
}) async {
  final saved = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: const Color(0x99000000),
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (context, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
    pageBuilder: (context, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _MeasureCard(canSkip: canSkip),
      ),
    ),
  );
  // Closing it any other way counts as skipping, so she is not nagged.
  if (saved == null && canSkip && auth.signedIn && auth.profile.shouldAsk) {
    auth.saveProfile(const Profile(skipped: true));
  }
  return saved ?? false;
}

class _MeasureCard extends StatefulWidget {
  const _MeasureCard({required this.canSkip});

  final bool canSkip;

  @override
  State<_MeasureCard> createState() => _MeasureCardState();
}

class _MeasureCardState extends State<_MeasureCard> {
  late final TextEditingController _h = TextEditingController(
    text: _num(auth.profile.heightCm),
  );
  late final TextEditingController _w = TextEditingController(
    text: _num(auth.profile.weightKg),
  );
  bool _tried = false;

  static String _num(double? v) =>
      v == null ? '' : (v == v.roundToDouble() ? '${v.round()}' : '$v');

  @override
  void dispose() {
    _h.dispose();
    _w.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  String? _hErr() {
    final v = _parse(_h);
    if (v == null) return _tried ? 'Add your height' : null;
    return v < 120 || v > 210 ? 'Between 120 and 210 cm' : null;
  }

  String? _wErr() {
    final v = _parse(_w);
    if (v == null) return _tried ? 'Add your weight' : null;
    return v < 30 || v > 180 ? 'Between 30 and 180 kg' : null;
  }

  void _save() {
    setState(() => _tried = true);
    if (_hErr() != null || _wErr() != null) return;
    auth.saveProfile(Profile(heightCm: _parse(_h), weightKg: _parse(_w)));
    Navigator.of(context).pop(true);
  }

  void _skip() {
    auth.saveProfile(
      Profile(
        heightCm: auth.profile.heightCm,
        weightKg: auth.profile.weightKg,
        skipped: true,
      ),
    );
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final digits = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('YOUR SIZE', style: mono(weight: FontWeight.w700)),
              if (!widget.canSkip)
                Hoverable(
                  onTap: () => Navigator.of(context).pop(false),
                  semanticLabel: 'Close',
                  builder: (_, active) => Text(
                    'CLOSE ✕',
                    style: mono(weight: FontWeight.w600).copyWith(
                      decoration: TextDecoration.underline,
                      decorationThickness: active ? 2 : 1,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('WHAT FITS YOU?', style: display(36, spacing: -0.04)),
          const SizedBox(height: 10),
          const Text(
            'Tell us your height and weight and we will show the dresses that fit you, and the size to take. Only you can see this.',
            style: TextStyle(color: kMute, fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 22),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _h,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [digits],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                  decoration: vInput('Height (cm)', hint: 'e.g. 162').copyWith(
                    errorText: _hErr(),
                    errorStyle: mono(size: 10, color: kBlack),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _w,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [digits],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  onChanged: (_) => setState(() {}),
                  decoration: vInput('Weight (kg)', hint: 'e.g. 56').copyWith(
                    errorText: _wErr(),
                    errorStyle: mono(size: 10, color: kBlack),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          VButton(label: 'Save', onTap: _save),
          if (widget.canSkip) ...[
            const SizedBox(height: 16),
            Center(
              child: Hoverable(
                onTap: _skip,
                semanticLabel: 'Skip for now',
                builder: (_, active) => Text(
                  'SKIP FOR NOW',
                  style: mono(weight: FontWeight.w600).copyWith(
                    decoration: TextDecoration.underline,
                    decorationThickness: active ? 2 : 1,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
