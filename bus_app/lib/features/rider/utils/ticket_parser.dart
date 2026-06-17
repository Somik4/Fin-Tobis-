import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class TicketParser {
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  Future<String?> parseBusLine(String imagePath) async {
    final InputImage inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText =
        await _textRecognizer.processImage(inputImage);

    String text = recognizedText.text;

    // Convert to uppercase for easier matching
    String upperText = text.toUpperCase();

    // Pattern 1: Explicit "Line 41" or "Ligne 41" or "L-41"
    RegExp linePattern =
        RegExp(r"(?:Voyage ligne)\s*[:#-]?\s*(\d+)", caseSensitive: false);
    Iterable<RegExpMatch> matches = linePattern.allMatches(upperText);

    if (matches.isNotEmpty) {
      return "Line ${matches.first.group(1)}";
    }

    // Pattern 2: Look for 1-3 digit numbers that are isolated or look like bus numbers
    // This is a fallback if no keywords are found
    RegExp soloNumberPattern = RegExp(r"\b(\d{1,3})\b");
    Iterable<RegExpMatch> soloMatches = soloNumberPattern.allMatches(text);

    for (var m in soloMatches) {
      String? val = m.group(1);
      if (val != null) {
        // Simple heuristic: if it's a small number, it might be the bus line
        int? numVal = int.tryParse(val);
        if (numVal != null && numVal > 0 && numVal < 999) {
          return "Line $val";
        }
      }
    }

    return null; // No clear line found
  }

  void close() {
    _textRecognizer.close();
  }
}
