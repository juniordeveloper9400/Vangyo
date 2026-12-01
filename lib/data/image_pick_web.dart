import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

const bool canPickImage = true;

/// Opens the browser's file chooser (on a phone, with [camera], the front
/// camera). No plugin: a plain <input type="file">.
Future<Uint8List?> pickImage({bool camera = false}) {
  final done = Completer<Uint8List?>();
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'image/*';
  if (camera) input.setAttribute('capture', 'user');

  void finish(Uint8List? bytes) {
    if (!done.isCompleted) done.complete(bytes);
  }

  input.addEventListener(
    'change',
    ((web.Event _) {
      final file = input.files?.item(0);
      if (file == null) return finish(null);
      final reader = web.FileReader();
      reader.addEventListener(
        'load',
        ((web.Event _) {
          final result = reader.result;
          if (result == null) return finish(null);
          finish((result as JSArrayBuffer).toDart.asUint8List());
        }).toJS,
      );
      reader.addEventListener('error', ((web.Event _) => finish(null)).toJS);
      reader.readAsArrayBuffer(file);
    }).toJS,
  );
  input.addEventListener('cancel', ((web.Event _) => finish(null)).toJS);
  input.click();
  return done.future;
}
