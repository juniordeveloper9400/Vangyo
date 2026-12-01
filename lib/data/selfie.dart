import 'dart:typed_data';
import 'dart:ui' as ui;

/// Turns a photo from the camera or gallery into a small square PNG, cropped to
/// the middle. Small enough to keep on the device, big enough for the face on
/// the 3D body. Returns null if the file is not an image.
Future<Uint8List?> prepareSelfie(Uint8List raw, {int size = 256}) async {
  try {
    final codec = await ui.instantiateImageCodec(raw, targetWidth: 640);
    final frame = await codec.getNextFrame();
    codec.dispose();
    final img = frame.image;
    final side = img.width < img.height ? img.width : img.height;
    final src = ui.Rect.fromLTWH(
      (img.width - side) / 2,
      (img.height - side) / 2 - (img.height - side) * 0.12, // faces sit high
      side.toDouble(),
      side.toDouble(),
    ).intersect(ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()));
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawImageRect(
      img,
      src,
      ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final pic = rec.endRecording();
    final out = await pic.toImage(size, size);
    pic.dispose();
    final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    out.dispose();
    return bytes?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}
