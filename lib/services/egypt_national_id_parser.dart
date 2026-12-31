class NationalIdParseResult {
  final bool isValid;
  final String normalizedId;
  final String? errorMessage;
  final String birthDateFormatted;
  final int? age;
  final String gender;
  final String governorate;

  const NationalIdParseResult({
    required this.isValid,
    required this.normalizedId,
    this.errorMessage,
    this.birthDateFormatted = '',
    this.age,
    this.gender = '',
    this.governorate = '',
  });
}

class OcrIdExtraction {
  final String rawText;
  final String? nationalId;
  final NationalIdParseResult? parsedId;
  final String? suggestedName;
  final String? suggestedAddress;
  final List<String> candidateLines;

  const OcrIdExtraction({
    required this.rawText,
    this.nationalId,
    this.parsedId,
    this.suggestedName,
    this.suggestedAddress,
    this.candidateLines = const [],
  });
}

class EgyptNationalIdParser {
  static const Map<String, String> governorates = {
    '01': 'القاهرة',
    '02': 'الإسكندرية',
    '03': 'بورسعيد',
    '04': 'السويس',
    '11': 'دمياط',
    '12': 'الدقهلية',
    '13': 'الشرقية',
    '14': 'القليوبية',
    '15': 'كفر الشيخ',
    '16': 'الغربية',
    '17': 'المنوفية',
    '18': 'البحيرة',
    '19': 'الإسماعيلية',
    '21': 'الجيزة',
    '22': 'بني سويف',
    '23': 'الفيوم',
    '24': 'المنيا',
    '25': 'أسيوط',
    '26': 'سوهاج',
    '27': 'قنا',
    '28': 'أسوان',
    '29': 'الأقصر',
    '31': 'البحر الأحمر',
    '32': 'الوادي الجديد',
    '33': 'مطروح',
    '34': 'شمال سيناء',
    '35': 'جنوب سيناء',
    '88': 'خارج الجمهورية',
  };

  /// Converts Arabic-Indic (٠-٩) and Persian (۰-۹) digits to Western digits (0-9).
  static String normalizeDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final idx1 = arabicIndic.indexOf(ch);
      if (idx1 != -1) {
        buffer.write(idx1);
        continue;
      }
      final idx2 = easternArabic.indexOf(ch);
      if (idx2 != -1) {
        buffer.write(idx2);
        continue;
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  /// Extracts digits only after normalizing Arabic/Persian numerals.
  static String digitsOnly(String input) {
    return normalizeDigits(input).replaceAll(RegExp(r'[^0-9]'), '');
  }

  static NationalIdParseResult parse(String rawInput, {DateTime? now}) {
    final id = digitsOnly(rawInput);
    if (id.isEmpty) {
      return const NationalIdParseResult(
        isValid: false,
        normalizedId: '',
        errorMessage: 'يرجى إدخال الرقم القومي المكون من 14 رقماً',
      );
    }
    if (id.length != 14) {
      return NationalIdParseResult(
        isValid: false,
        normalizedId: id,
        errorMessage: 'الرقم القومي يجب أن يتكون من 14 رقماً (الحالي: ${id.length})',
      );
    }

    final centuryDigit = id[0];
    if (centuryDigit != '2' && centuryDigit != '3') {
      return NationalIdParseResult(
        isValid: false,
        normalizedId: id,
        errorMessage: 'الرقم القومي المصري يبدأ برقم 2 أو 3',
      );
    }

    final century = centuryDigit == '2' ? 1900 : 2000;
    final yy = int.parse(id.substring(1, 3));
    final mm = int.parse(id.substring(3, 5));
    final dd = int.parse(id.substring(5, 7));
    final year = century + yy;

    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) {
      return NationalIdParseResult(
        isValid: false,
        normalizedId: id,
        errorMessage: 'تاريخ الميلاد داخل الرقم القومي غير صحيح',
      );
    }

    final birthDate = DateTime(year, mm, dd);
    if (birthDate.year != year ||
        birthDate.month != mm ||
        birthDate.day != dd) {
      return NationalIdParseResult(
        isValid: false,
        normalizedId: id,
        errorMessage: 'تاريخ الميلاد داخل الرقم القومي غير صحيح',
      );
    }

    final referenceNow = now ?? DateTime.now();
    if (birthDate.isAfter(referenceNow)) {
      return NationalIdParseResult(
        isValid: false,
        normalizedId: id,
        errorMessage: 'تاريخ الميلاد لا يمكن أن يكون في المستقبل',
      );
    }

    final govCode = id.substring(7, 9);
    final governorate = governorates[govCode];
    if (governorate == null) {
      return NationalIdParseResult(
        isValid: false,
        normalizedId: id,
        errorMessage: 'كود المحافظة ($govCode) في الرقم القومي غير معروف',
      );
    }

    final genderDigit = int.parse(id[12]);
    final gender = genderDigit.isOdd ? 'ذكر' : 'أنثى';

    var age = referenceNow.year - birthDate.year;
    if (referenceNow.month < birthDate.month ||
        (referenceNow.month == birthDate.month &&
            referenceNow.day < birthDate.day)) {
      age--;
    }

    final formattedDate =
        '${dd.toString().padLeft(2, '0')}/${mm.toString().padLeft(2, '0')}/$year';

    return NationalIdParseResult(
      isValid: true,
      normalizedId: id,
      birthDateFormatted: formattedDate,
      age: age,
      gender: gender,
      governorate: governorate,
    );
  }

  /// Best-effort extraction of Egyptian National ID and Arabic name/address from OCR text.
  static OcrIdExtraction extractFromOcrText(String rawText) {
    final normalized = normalizeDigits(rawText);

    // Try finding contiguous or space-separated 14 digits starting with 2 or 3.
    String? foundId;
    final directMatches = RegExp(r'\b[23]\d{13}\b').allMatches(normalized);
    for (final m in directMatches) {
      final candidate = m.group(0)!;
      if (parse(candidate).isValid) {
        foundId = candidate;
        break;
      }
    }

    // Fallback: remove spaces/dashes within lines to catch split digits like "2880815 0101234"
    if (foundId == null) {
      for (final line in normalized.split(RegExp(r'[\r\n]+'))) {
        final compactDigits = line.replaceAll(RegExp(r'[^0-9]'), '');
        final matches = RegExp(r'[23]\d{13}').allMatches(compactDigits);
        for (final m in matches) {
          final candidate = m.group(0)!;
          if (parse(candidate).isValid) {
            foundId = candidate;
            break;
          }
        }
        if (foundId != null) break;
      }
    }

    // Filter meaningful Arabic lines for name & address suggestions
    const ignoreWords = [
      'جمهورية',
      'مصر',
      'العربية',
      'بطاقة',
      'تحقيق',
      'الشخصية',
      'الرقم',
      'القومي',
      'وزارة',
      'الداخلية',
      'الأحوال',
      'المدنية',
    ];

    final arabicLines = <String>[];
    for (final rawLine in rawText.split(RegExp(r'[\r\n]+'))) {
      final cleaned = rawLine
          .replaceAll(RegExp(r'[^\u0600-\u06FF0-9٠-٩\s\-/،.]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (cleaned.length < 4) continue;
      final hasArabic = RegExp(r'[\u0600-\u06FF]{2,}').hasMatch(cleaned);
      if (!hasArabic) continue;
      final isBoilerplate =
          ignoreWords.any((w) => cleaned.contains(w)) && cleaned.split(' ').length <= 4;
      if (isBoilerplate) continue;
      arabicLines.add(cleaned);
    }

    String? suggestedName;
    String? suggestedAddress;

    // Name on front of Egyptian ID typically has 2-5 Arabic words without digits
    for (final line in arabicLines) {
      final noDigits = !RegExp(r'[0-9٠-٩]').hasMatch(line);
      final words = line.split(' ').where((w) => w.length >= 2).toList();
      if (noDigits && words.length >= 2 && words.length <= 6) {
        if (suggestedName == null) {
          suggestedName = line;
        } else if (suggestedAddress == null && line != suggestedName) {
          suggestedAddress = line;
        }
      } else if (suggestedAddress == null && line != suggestedName) {
        // Lines with street/apartment numbers or governorate names often represent address
        suggestedAddress = line;
      }
    }

    return OcrIdExtraction(
      rawText: rawText,
      nationalId: foundId,
      parsedId: foundId != null ? parse(foundId) : null,
      suggestedName: suggestedName,
      suggestedAddress: suggestedAddress,
      candidateLines: arabicLines,
    );
  }
}
