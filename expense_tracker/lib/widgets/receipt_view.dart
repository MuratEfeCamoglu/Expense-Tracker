import 'dart:io';

import 'package:material_ui/material_ui.dart';
import '../services/receipts.dart';

/// Resolves a stored receipt [name] or a just-picked [path] to its file.
Future<File> _resolve(String? name, String? path) async =>
    path != null ? File(path) : Receipts.file(name!);

/// Small receipt preview; tapping opens it full screen.
class ReceiptThumbnail extends StatefulWidget {
  final String? name;
  final String? path;
  final double size;

  const ReceiptThumbnail({super.key, this.name, this.path, this.size = 48})
    : assert(name != null || path != null);

  @override
  State<ReceiptThumbnail> createState() => _ReceiptThumbnailState();
}

class _ReceiptThumbnailState extends State<ReceiptThumbnail> {
  // Resolved once, not on every rebuild of the row.
  late Future<File> _file = _resolve(widget.name, widget.path);

  @override
  void didUpdateWidget(ReceiptThumbnail old) {
    super.didUpdateWidget(old);
    if (old.name != widget.name || old.path != widget.path) {
      _file = _resolve(widget.name, widget.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ReceiptThumbnail(:name, :path, :size) = widget;
    return Semantics(
      button: true,
      label: 'Fişi aç',
      child: GestureDetector(
        onTap: () => showReceipt(context, name: name, path: path),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: size,
            height: size,
            // Inset hairline in pure black/white so the photo edge never
            // blends into the card or picks up a tinted fringe.
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0x1AFFFFFF)
                    : const Color(0x1A000000),
              ),
            ),
            child: FutureBuilder<File>(
              future: _file,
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
