import 'package:share_plus/share_plus.dart';

/// Opens Android's share sheet (an ACTION_SEND intent), so the user picks
/// which app receives the text.
class ShareService {
  Future<void> shareText(String text, {String? subject}) async {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject));
  }
}
