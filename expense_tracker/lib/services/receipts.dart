import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Receipt photos live in the app's documents folder; entries keep only the
/// file name, so the folder can move (e.g. iOS reinstalls).
class Receipts {
  /// Replaceable in tests.
  static Future<Directory> Function() baseDirectory =
      getApplicationDocumentsDirectory;

  static Future<Directory> directory() async {
    final dir = Directory(p.join((await baseDirectory()).path, 'receipts'));
    await dir.create(recursive: true);
    return dir;
  }

  /// Copies the picked photo in and returns its file name.
  static Future<String> save(String sourcePath) async {
    final ext = p.extension(sourcePath).toLowerCase();
    final name =
        'receipt_${DateTime.now().microsecondsSinceEpoch}${ext.isEmpty ? '.jpg' : ext}';
    await File(sourcePath).copy(p.join((await directory()).path, name));
    return name;
  }

  static Future<File> file(String name) async =>
      File(p.join((await directory()).path, name));

  /// Deletes photos no entry refers to (deleted entries, replaced photos).
  /// Run at launch only: a deleted entry can still be restored with undo.
  static Future<int> prune(Set<String> keep) async {
    var removed = 0;
    await for (final f in (await directory()).list()) {
      if (f is File && !keep.contains(p.basename(f.path))) {
        await f.delete();
        removed++;
      }
    }
    return removed;
  }
}
