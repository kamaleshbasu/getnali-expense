import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Best guess at when a photo or screenshot was taken, for receipts that
/// print no date (a Wise transfer's Details tab, for example).
///
/// Tries, in order: EXIF DateTimeOriginal, a date in the file name
/// (Screenshot_20261116-184700.png, IMG_20261116_…, PXL_20261116…), then the
/// file's modified time if it is clearly older than [now].
DateTime? captureDate({required Uint8List bytes, String? fileName, DateTime? lastModified, DateTime? now}) {
  final today = now ?? DateTime.now();
  bool plausible(DateTime d) => d.year >= 2000 && !d.isAfter(today.add(const Duration(days: 1)));

  try {
    final exif = img.decodeJpgExif(bytes);
    final raw = exif?.exifIfd['DateTimeOriginal']?.toString() ?? exif?.imageIfd['DateTime']?.toString();
    final m = RegExp(r'^(\d{4}):(\d{2}):(\d{2})').firstMatch(raw ?? '');
    if (m != null) {
      final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
      if (plausible(d)) return d;
    }
  } catch (_) {
    // Not a JPEG, or no EXIF.
  }

  if (fileName != null) {
    final m = RegExp(r'(20\d{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12]\d|3[01])').firstMatch(fileName);
    if (m != null) {
      final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
      if (plausible(d)) return d;
    }
  }

  // Pickers often copy the file, which resets its time to now; ignore that.
  if (lastModified != null && today.difference(lastModified) > const Duration(minutes: 5)) {
    return DateTime(lastModified.year, lastModified.month, lastModified.day);
  }
  return null;
}
