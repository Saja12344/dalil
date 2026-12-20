import 'package:url_launcher/url_launcher.dart';

import 'analytics/analytics.dart';

/// "Report a mistake": opens the mail app with the item already named, so
/// the team knows exactly which station or place the report is about.
abstract final class Report {
  static const email = 'cortechsol@gmail.com';

  static Future<bool> send({required bool ar, required String kind, required String id, required String name}) {
    Analytics.report(kind, id);
    final subject = ar ? 'بلاغ دليل: $name' : 'Dalil report: $name';
    final body = ar
        ? 'وش الخطأ أو المعلومة الناقصة؟\n\n\n—\nالنوع: $kind\nالمعرّف: $id'
        : 'What is wrong or missing?\n\n\n—\nType: $kind\nID: $id';
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
  }
}
