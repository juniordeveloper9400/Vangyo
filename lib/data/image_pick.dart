import 'dart:typed_data';

import 'image_pick_stub.dart'
    if (dart.library.js_interop) 'image_pick_web.dart'
    as impl;

/// Lets the shopper take a selfie ([camera]) or choose a photo. Returns the
/// image file's bytes, or null if they cancelled or it is not possible here.
Future<Uint8List?> pickImage({bool camera = false}) =>
    impl.pickImage(camera: camera);

/// True where the app can open the camera or a file chooser.
bool get canPickImage => impl.canPickImage;
