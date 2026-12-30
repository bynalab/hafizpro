import 'dart:io';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class VerseShareController {
  VerseShareController._();

  static const double _pixelRatio = 3;

  /// Saves [image] as a PNG and opens the phone's share menu with [text].
  /// Returns false if people close the menu without sharing.
  ///
  /// [origin] is where the menu points to on an iPad.
  static Future<bool> share({
    required RenderRepaintBoundary image,
    required String text,
    Rect? origin,
  }) async {
    final picture = await image.toImage(pixelRatio: _pixelRatio);
    final data = await picture.toByteData(format: ImageByteFormat.png);
    picture.dispose();
    if (data == null) throw StateError('The verse image is empty');

    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/hafiz_pro_verse.png');
    await file.writeAsBytes(data.buffer.asUint8List());

    final result = await Share.shareXFiles(
      [XFile(file.path, mimeType: 'image/png')],
      text: text,
      sharePositionOrigin: origin,
    );
    return result.status != ShareResultStatus.dismissed;
  }
}
