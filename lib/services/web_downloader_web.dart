import 'package:web/web.dart' as web;

Future<String> triggerWebDownload({
  required String url,
  required String fileName,
}) async {
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..target = '_blank'
    ..rel = 'noopener noreferrer'
    ..style.display = 'none';

  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();

  return 'Unduhan Browser ($fileName)';
}
