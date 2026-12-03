/// Saves a generated/downloaded file:
/// - Web: triggers a browser download.
/// - Android/iOS: writes to the temp directory then opens the share sheet.
library;

export 'file_saver_io.dart' if (dart.library.js_interop) 'file_saver_web.dart';
