import 'package:url_launcher/url_launcher.dart';

/// Public pages served from Firebase Hosting (see the `legal/` folder).
class AppLinks {
  static final Uri privacyPolicy = Uri.parse(
    'https://house-backend.web.app/privacy.html',
  );
  static final Uri support = Uri.parse(
    'https://house-backend.web.app/support.html',
  );

  static Future<void> open(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
