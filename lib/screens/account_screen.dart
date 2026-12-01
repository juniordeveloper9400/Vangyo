import 'package:flutter/material.dart';

import '../data/auth.dart';
import '../data/fit.dart';
import '../data/products.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'fit_screen.dart';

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
}) {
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
    pageBuilder: (context, _, _) => Center(
      child: _AuthCard(reason: reason, createFirst: createFirst),
    ),
  );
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
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kSoft,
                  border: Border.all(color: kBlack),
                ),
                child: Row(
                  children: [
                    _Face(p),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MY FIT DETAILS',
                            style: mono(size: 11, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.hasBody
                                ? '${p.heightCm!.round()} cm · ${p.weightKg!.round()} kg · ${kSkinTones[p.skin].name}'
                                    .toUpperCase()
                                : 'NOT ADDED YET',
                            style: mono(size: 11, color: kMute, spacing: 0.06),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              VButton(
                label: p.hasBody ? 'Edit my fit details' : 'Add my fit details',
                onTap: () {
                  Navigator.of(context).pop();
                  showFitCheck(context, kProducts.first, addToCart: false);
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

/// The shopper's selfie in a circle, or their initial.
class _Face extends StatelessWidget {
  const _Face(this.profile);

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: kWhite,
        border: Border.all(color: kBlack),
      ),
      clipBehavior: Clip.antiAlias,
      child: profile.selfie != null
          ? Image.memory(profile.selfie!, fit: BoxFit.cover)
          : Icon(Icons.person_outline, color: kBlack, size: 28),
    );
  }
}
