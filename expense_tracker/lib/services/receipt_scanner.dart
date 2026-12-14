import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../utils/format.dart';

/// A recognized text line and its vertical extent on the photo.
typedef ReceiptLine = ({String text, double top, double bottom});

/// Reads the receipt photo on the device and returns its total, or null when
/// none is found or OCR is unavailable (ML Kit runs only on Android and iOS).
Future<double?> scanReceiptTotal(String path) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(InputImage.fromFilePath(path));
    return receiptTotal([
      for (final block in result.blocks)
        for (final line in block.lines)
          (
            text: line.text,
            top: line.boundingBox.top,
            bottom: line.boundingBox.bottom,
          ),
    ]);
  } catch (e) {
    debugPrint('Receipt OCR failed: $e');
    return null;
  } finally {
    await recognizer.close();
  }
}

// "55,00", "*1.234,50", "₺55.00"; skips dates such as 14.12.2026.
final _amount = RegExp(
  r'(?<![\d.,/])(\d{1,3}(?:[.,]\d{3})+|\d+)[.,]\d{2}(?![.,/]?\d)',
);
final _totalWord = RegExp(r'TOPLAM|TOTAL|TUTAR|ÖDENECEK|ODENECEK');
// Tax lines, subtotal, cash handed over and change are never the total.
final _notTotal = RegExp(r'KDV|ARA\s*TOP|NAK[İI]T|PARA\s*[ÜU]ST|KART\s*NO');

Iterable<double> _amountsIn(String text) => _amount
    .allMatches(text)
    .map((m) => parseAmount(m[0]!))
    .whereType<double>()
    .where((v) => v > 0);

double? _max(Iterable<double> values) =>
    values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);

/// Picks the total from OCR lines: the amount on a "TOPLAM" line, or on a
/// line beside it (ML Kit often splits the label and price into two columns).
/// Without such a line, falls back to the largest amount on the receipt.
double? receiptTotal(List<ReceiptLine> lines) {
  final candidates = <double>[];
  for (final label in lines) {
    final upper = upperTr(label.text);
    if (!_totalWord.hasMatch(upper) || _notTotal.hasMatch(upper)) continue;
    final same = _amountsIn(label.text);
    if (same.isNotEmpty) {
      candidates.addAll(same);
      continue;
    }
    for (final other in lines) {
      final middle = (other.top + other.bottom) / 2;
      if (middle >= label.top && middle <= label.bottom) {
        candidates.addAll(_amountsIn(other.text));
      }
    }
  }
  return _max(candidates) ??
      _max([
        for (final l in lines)
          if (!_notTotal.hasMatch(upperTr(l.text))) ..._amountsIn(l.text),
      ]);
}
