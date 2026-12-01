import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/auth.dart';
import '../data/fit.dart';
import '../data/image_pick.dart';
import '../data/products.dart';
import '../data/selfie.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart' show Tag;
import '../widgets/tryon_view.dart';
import 'account_screen.dart' show vInput;

/// The fit check: the shopper adds their selfie, height, weight and body
/// colour, and sees the dress on a 3D body of that size. Returns the size they
/// chose when they press "Add to cart", or null if they close it.
///
/// With [addToCart] false it is just the editor for their fit details.
Future<String?> showFitCheck(
  BuildContext context,
  Product product, {
  String? size,
  String? colour,
  bool addToCart = true,
}) {
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 220),
    transitionBuilder: (context, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
    pageBuilder: (context, _, _) => Material(
      color: kWhite,
      child: FitScreen(
        product: product,
        size: size,
        colour: colour,
        addToCart: addToCart,
      ),
    ),
  );
}

class FitScreen extends StatefulWidget {
  const FitScreen({
    super.key,
    required this.product,
    this.size,
    this.colour,
    this.addToCart = true,
  });

  final Product product;
  final String? size;
  final String? colour;
  final bool addToCart;

  @override
  State<FitScreen> createState() => _FitScreenState();
}

class _FitScreenState extends State<FitScreen> {
  late Profile _profile = auth.profile;
  late final TextEditingController _h = TextEditingController(
    text: _num(_profile.heightCm),
  );
  late final TextEditingController _w = TextEditingController(
    text: _num(_profile.weightKg),
  );
  String? _picked; // the size the shopper tapped
  bool _busy = false;

  static String _num(double? v) =>
      v == null ? '' : (v == v.roundToDouble() ? '${v.round()}' : '$v');

  @override
  void dispose() {
    _h.dispose();
    _w.dispose();
    super.dispose();
  }

  Product get _p => widget.product;
  BodyEstimate? get _body => _profile.body;

  String get _size {
    if (_picked != null && _p.sizes.contains(_picked)) return _picked!;
    final b = _body;
    if (b != null) return recommendSize(_p, b);
    final asked = widget.size;
    if (asked != null && _p.sizes.contains(asked)) return asked;
    return _p.sizes.contains('M') ? 'M' : _p.sizes.first;
  }

  void _edit(Profile next) {
    setState(() => _profile = next);
    auth.saveProfile(next);
  }

  void _measuresChanged() {
    final h = double.tryParse(_h.text.replaceAll(',', '.'));
    final w = double.tryParse(_w.text.replaceAll(',', '.'));
    final next = Profile(
      heightCm: h,
      weightKg: w,
      skin: _profile.skin,
      selfie: _profile.selfie,
    );
    _edit(next);
  }

  Future<void> _pickSelfie({required bool camera}) async {
    setState(() => _busy = true);
    try {
      final raw = await pickImage(camera: camera);
      if (raw == null) return;
      final png = await prepareSelfie(raw);
      if (!mounted) return;
      if (png == null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('THAT FILE IS NOT A PHOTO I CAN READ.')),
        );
        return;
      }
      _edit(_profile.copyWith(selfie: png));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _hError() {
    final t = _h.text.trim();
    if (t.isEmpty) return null;
    final v = double.tryParse(t.replaceAll(',', '.'));
    return v == null || v < 120 || v > 210 ? 'Between 120 and 210 cm' : null;
  }

  String? _wError() {
    final t = _w.text.trim();
    if (t.isEmpty) return null;
    final v = double.tryParse(t.replaceAll(',', '.'));
    return v == null || v < 30 || v > 180 ? 'Between 30 and 180 kg' : null;
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 860;
    final body = _body ?? BodyEstimate.sample;
    final fit = evaluateFit(_p, _size, body);

    final view = TryOnView(
      product: _p,
      size: _size,
      body: body,
      skin: _profile.skin,
      fit: fit,
      selfie: _profile.selfie,
      sample: _body == null,
    );

    final panel = _panel(fit);
    final bar = _bar();

    if (wide) {
      return Row(
        children: [
          Expanded(
            flex: 11,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: kWhite,
                border: Border(right: BorderSide(color: kBlack)),
              ),
              child: view,
            ),
          ),
          Expanded(
            flex: 10,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(36, 30, 36, 24),
                    child: panel,
                  ),
                ),
                bar,
              ],
            ),
          ),
        ],
      );
    }
    final safe = MediaQuery.paddingOf(context);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(top: safe.top),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * 0.58).clamp(
                    380.0,
                    560.0,
                  ),
                  child: view,
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                  child: panel,
                ),
              ],
            ),
          ),
        ),
        bar,
      ],
    );
  }

  // ───────── The bottom bar: add to cart ─────────

  Widget _bar() {
    final safe = MediaQuery.paddingOf(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        wideBarPad,
        12,
        wideBarPad,
        12 + safe.bottom,
      ),
      decoration: const BoxDecoration(
        color: kWhite,
        border: Border(top: BorderSide(color: kBlack)),
      ),
      child: widget.addToCart
          ? VButton(
              label: 'Add to cart — size $_size — ${inr(_p.price)}',
              onTap: () => Navigator.of(context).pop(_size),
            )
          : VButton(label: 'Done', onTap: () => Navigator.of(context).pop()),
    );
  }

  static const double wideBarPad = 20;

  // ───────── The panel ─────────

  Widget _panel(FitResult fit) {
    final u = auth.user;
    final hErr = _hError();
    final wErr = _wError();
    final b = _body;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.addToCart ? 'FIT CHECK' : 'MY FIT DETAILS',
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
        const SizedBox(height: 14),
        Text(_p.name.toUpperCase(), style: display(40, spacing: -0.035)),
        const SizedBox(height: 8),
        Text(
          '${inr(_p.price)} · ${_p.shop.name}'.toUpperCase(),
          style: mono(color: kMute),
        ),
        if (u != null) ...[
          const SizedBox(height: 6),
          Text(
            'HI ${u.name.split(' ').first.toUpperCase()} — YOUR DETAILS ARE SAVED ON THIS DEVICE.',
            style: mono(size: 10, color: kMute, spacing: 0.06),
          ),
        ],

        // ── About you ──
        const SizedBox(height: 26),
        Text('1 · ABOUT YOU', style: mono(weight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _h,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: (_) => _measuresChanged(),
                decoration: vInput('Height (cm)', hint: 'e.g. 162').copyWith(
                  errorText: hErr,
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
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                onChanged: (_) => _measuresChanged(),
                decoration: vInput('Weight (kg)', hint: 'e.g. 56').copyWith(
                  errorText: wErr,
                  errorStyle: mono(size: 10, color: kBlack),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'BODY COLOUR — ${kSkinTones[_profile.skin].name}'.toUpperCase(),
          style: mono(),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < kSkinTones.length; i++)
              Hoverable(
                onTap: () => _edit(_profile.copyWith(skin: i)),
                semanticLabel:
                    'Body colour ${kSkinTones[i].name}${_profile.skin == i ? ', selected' : ''}',
                builder: (_, active) => AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 42,
                  height: 42,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: kBlack,
                      width: _profile.skin == i ? 2 : (active ? 1.5 : 1),
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(kSkinTones[i].argb),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 22),
        Text('YOUR SELFIE (OPTIONAL)', style: mono()),
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kSoft,
                border: Border.all(color: kBlack),
              ),
              clipBehavior: Clip.antiAlias,
              child: _profile.selfie != null
                  ? Image.memory(_profile.selfie!, fit: BoxFit.cover)
                  : const Icon(Icons.face_outlined, size: 32, color: kBlack),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: canPickImage
                  ? Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MiniButton(
                          _busy ? 'Opening…' : 'Take a selfie',
                          _busy ? null : () => _pickSelfie(camera: true),
                        ),
                        _MiniButton(
                          'Choose a photo',
                          _busy ? null : () => _pickSelfie(camera: false),
                        ),
                        if (_profile.selfie != null)
                          _MiniButton(
                            'Remove',
                            () => _edit(_profile.copyWith(clearSelfie: true)),
                          ),
                      ],
                    )
                  : Text(
                      'OPEN VANGYO IN A BROWSER TO ADD A SELFIE.',
                      style: mono(size: 10, color: kMute),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'YOUR PHOTO STAYS ON THIS DEVICE. IT ONLY GIVES THE 3D BODY YOUR FACE.',
          style: mono(size: 9, color: kMute, spacing: 0.06),
        ),

        // ── The size ──
        const SizedBox(height: 26),
        Text('2 · SIZE', style: mono(weight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _p.sizes)
              Hoverable(
                onTap: () => setState(() => _picked = s),
                semanticLabel: 'Size $s${_size == s ? ', selected' : ''}',
                builder: (_, active) => AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _size == s ? kBlack : (active ? kSoft : kWhite),
                    border: Border.all(color: kBlack),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        s,
                        style: mono(
                          size: 14,
                          weight: FontWeight.w700,
                          spacing: 0.02,
                        ).copyWith(color: _size == s ? kWhite : kBlack),
                      ),
                      if (b != null && recommendSize(_p, b) == s)
                        Text(
                          'BEST',
                          style: mono(
                            size: 8,
                            weight: FontWeight.w700,
                            spacing: 0.06,
                            color: _size == s ? kWhite : kBlack,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),

        // ── The fit ──
        const SizedBox(height: 26),
        Text('3 · HOW IT FITS', style: mono(weight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (b == null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kSoft,
              border: Border.all(color: kBlack),
            ),
            child: Text(
              'ADD YOUR HEIGHT AND WEIGHT ABOVE. THE 3D BODY AND THE FIT CHECK UPDATE AS YOU TYPE. UNTIL THEN YOU ARE LOOKING AT A TYPICAL BODY.',
              style: mono(size: 11, spacing: 0.06),
            ),
          )
        else ...[
          Text(
            fit.headline,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 14),
          for (final a in fit.areas) _AreaRow(a),
          _LengthRow(_p, fit.hem),
          const SizedBox(height: 12),
          Text(
            'ESTIMATED FROM YOUR HEIGHT AND WEIGHT. REAL BODIES DIFFER, SO TRY IT ON IN THE SHOP — THEY WILL HOLD IT FOR YOU.',
            style: mono(size: 9, color: kMute, spacing: 0.06),
          ),
        ],
        if (widget.colour != null &&
            widget.colour != _p.colours.first.name) ...[
          const SizedBox(height: 10),
          Text(
            'THE 3D DRESS SHOWS THE PHOTO COLOUR (${_p.colours.first.name}). YOU CHOSE ${widget.colour}.'
                .toUpperCase(),
            style: mono(size: 9, color: kMute, spacing: 0.06),
          ),
        ],
      ],
    );
  }
}

class _AreaRow extends StatelessWidget {
  const _AreaRow(this.a);

  final AreaFit a;

  @override
  Widget build(BuildContext context) {
    final strong = a.level == FitLevel.tooTight || a.level == FitLevel.loose;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kHair)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(a.area, style: mono(weight: FontWeight.w700)),
          ),
          Expanded(
            child: Text(
              'YOU ${a.bodyCm.round()} CM · DRESS ${a.garmentCm.round()} CM',
              style: mono(size: 11, color: kMute, spacing: 0.04),
            ),
          ),
          Tag(a.level.label, outline: !strong),
        ],
      ),
    );
  }
}

class _LengthRow extends StatelessWidget {
  const _LengthRow(this.p, this.hem);

  final Product p;
  final HemInfo hem;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kHair)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text('LENGTH', style: mono(weight: FontWeight.w700)),
          ),
          Expanded(
            child: Text(
              'THE HEM ${hem.description}.'.toUpperCase(),
              style: mono(size: 11, color: kMute, spacing: 0.04),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton(this.label, this.onTap);

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Hoverable(
      onTap: onTap,
      semanticLabel: label,
      builder: (_, active) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: active ? kBlack : kWhite,
          border: Border.all(color: onTap == null ? kHair : kBlack),
        ),
        child: Text(
          label.toUpperCase(),
          style: mono(
            size: 11,
            weight: FontWeight.w700,
            color: active ? kWhite : (onTap == null ? kDim : kBlack),
          ),
        ),
      ),
    );
  }
}
