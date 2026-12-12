import 'dart:io';

import 'package:material_ui/material_ui.dart';
import '../services/receipts.dart';

/// Resolves a stored receipt [name] or a just-picked [path] to its file.
Future<File> _resolve(String? name, String? path) async =>
    path != null ? File(path) : Receipts.file(name!);

/// Small receipt preview; tapping opens it full screen.
class ReceiptThumbnail extends StatelessWidget {
  final String? name;
  final String? path;
  final double size;

  const ReceiptThumbnail({super.key, this.name, this.path, this.size = 48})
    : assert(name != null || path != null);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Fişi aç',
      child: GestureDetector(
        onTap: () => showReceipt(context, name: name, path: path),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox.square(
            dimension: size,
            child: FutureBuilder<File>(
              future: _resolve(name, path),
              builder: (context, snapshot) => snapshot.hasData
                  ? Image.file(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      cacheWidth: (size * 3).round(),
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined),
                    )
                  : const ColoredBox(color: Colors.black12),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showReceipt(BuildContext context, {String? name, String? path}) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: const Text('Fiş', style: TextStyle(color: Colors.white)),
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: FutureBuilder<File>(
            future: _resolve(name, path),
            builder: (context, snapshot) => snapshot.hasData
                ? InteractiveViewer(
                    maxScale: 5,
                    child: Center(
                      child: Image.file(
                        snapshot.data!,
                        errorBuilder: (_, _, _) => const Text(
                          'Fiş bulunamadı',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
