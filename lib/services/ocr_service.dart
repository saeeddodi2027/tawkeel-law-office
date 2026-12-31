import 'package:image_picker/image_picker.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

import 'egypt_national_id_parser.dart';

class OcrScanOutcome {
  final OcrIdExtraction extraction;
  final String imagePath;

  const OcrScanOutcome({
    required this.extraction,
    required this.imagePath,
  });
}

class OcrService {
  final ImagePicker _picker = ImagePicker();

  Future<OcrScanOutcome?> scanEgyptianId(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 92,
      maxWidth: 2000,
    );
    if (picked == null) {
      return null;
    }

    final text = await TesseractOcr.extractText(
      picked.path,
      config: const OCRConfig(
        language: 'ara+eng',
        engine: OCREngine.tesseract,
        options: {
          TesseractConfig.preserveInterwordSpaces: '1',
          TesseractConfig.pageSegMode: PageSegmentationMode.auto,
        },
      ),
    );

    final extraction = EgyptNationalIdParser.extractFromOcrText(text);
    return OcrScanOutcome(
      extraction: extraction,
      imagePath: picked.path,
    );
  }
}
