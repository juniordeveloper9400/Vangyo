import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/shops.dart';

/// Rings the shop (a `tel:` link: opens the dialler on a phone). Where there is
/// no phone to ring (a desktop browser), the number is copied instead and
/// shown, so it can be dialled from anywhere.
Future<void> callShop(BuildContext context, Shop shop) async {
  final messenger = ScaffoldMessenger.of(context);
  final mobile =
      !kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  var opened = false;
  if (mobile) {
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: shop.dial));
    } catch (_) {
      opened = false;
    }
  }
  if (opened) return;

  await Clipboard.setData(ClipboardData(text: shop.phone));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          'CALL ${shop.name} ON ${shop.phone} — NUMBER COPIED'.toUpperCase(),
        ),
        duration: const Duration(seconds: 5),
      ),
    );
}
