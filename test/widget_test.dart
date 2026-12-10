import 'package:expenses/domain/extracted_receipt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('schema closes every object', () {
    final s = receiptJsonSchema(['Groceries', 'Other']);
    expect(s['additionalProperties'], false);
    final props = (s['properties'] as Map).keys.toSet();
    expect((s['required'] as List).toSet(), props);
  });
}
