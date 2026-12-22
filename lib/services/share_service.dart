import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Opens Android's share sheet (an ACTION_SEND intent), so the user picks
/// which app receives the text.
class ShareService {
  Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }

  /// Saves [contents] in the temporary folder, then shares that file.
  Future<void> shareFile(String fileName, String contents) async {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/$fileName');
    await file.writeAsString(contents);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }
}
