import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/parsed_receipt.dart';
import 'receipt_parser.dart';

/// Runs Google ML Kit Text Recognition completely on-device (offline, zero API calls)
/// and feeds bounding-box lines into [ReceiptParser].
class ReceiptOcrService {
  TextRecognizer? _recognizer;

  TextRecognizer get _instance =>
      _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);

  Future<ParsedReceipt> scanReceiptFromFilePath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _instance.processImage(inputImage);

    final ocrLines = <OcrTextLine>[];
    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final box = line.boundingBox;
        ocrLines.add(
          OcrTextLine(
            text: line.text,
            left: box.left,
            top: box.top,
            right: box.right,
            bottom: box.bottom,
          ),
        );
      }
    }

    if (ocrLines.isEmpty && recognizedText.text.trim().isNotEmpty) {
      return ReceiptParser.parsePlainText(recognizedText.text);
    }

    return ReceiptParser.parse(ocrLines);
  }

  Future<void> dispose() async {
    await _recognizer?.close();
    _recognizer = null;
  }
}
