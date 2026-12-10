import 'package:expenses/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all four languages load and format placeholders', () async {
    for (final code in ['en', 'es', 'zh', 'ja']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      expect(l.navReceipts, isNotEmpty);
      expect(l.codeSentTo('a@b.co'), contains('a@b.co'));
      expect(l.receiptCount(3), contains('3'));
    }
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    expect(en.receiptCount(1), '1 receipt');
    expect(en.receiptCount(2), '2 receipts');
  });
}
