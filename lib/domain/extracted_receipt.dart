import 'dart:convert';

class ExtractedItem {
  ExtractedItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
    required this.category,
  });

  final String name;
  final double quantity;
  final double unitPrice;
  final double amount;
  final String category;

  factory ExtractedItem.fromJson(Map<String, dynamic> j) => ExtractedItem(
    name: (j['name'] ?? '').toString(),
    quantity: _num(j['quantity'], 1),
    unitPrice: _num(j['unit_price']),
    amount: _num(j['amount']),
    category: (j['category'] ?? '').toString(),
  );
}

class ExtractedTax {
  ExtractedTax({required this.label, required this.ratePercent, required this.amount});
  final String label;
  final double ratePercent;
  final double amount;

  factory ExtractedTax.fromJson(Map<String, dynamic> j) => ExtractedTax(
    label: (j['label'] ?? 'Tax').toString(),
    ratePercent: _num(j['rate_percent']),
    amount: _num(j['amount']),
  );
}

/// What the LLM returns for one receipt image or PDF.
class ExtractedReceipt {
  ExtractedReceipt({
    required this.kind,
    required this.merchant,
    required this.date,
    required this.currency,
    required this.items,
    required this.subtotal,
    required this.taxes,
    required this.tip,
    required this.discount,
    this.discountBeforeTax = false,
    this.invoiceNumber = '',
    required this.total,
    required this.paymentMethod,
    required this.category,
    required this.confidence,
    required this.notes,
    required this.rawJson,
  });

  /// receipt, invoice, payment (a transfer or payment confirmation) or other.
  final String kind;
  final String merchant;
  final DateTime? date;
  final String currency;
  final List<ExtractedItem> items;
  final double subtotal;
  final List<ExtractedTax> taxes;
  final double tip;
  final double discount;

  /// The discount came off the items before tax/service charge.
  final bool discountBeforeTax;
  final String invoiceNumber;
  final double total;
  final String paymentMethod;
  final String category;
  final double confidence;
  final String notes;
  final String rawJson;

  bool get isReceipt => kind != 'other';
  bool get isPayment => kind == 'payment';

  double get taxTotal => taxes.fold(0, (s, t) => s + t.amount);

  /// Every receipt in a model response: `{"receipts": [...]}`. A bare receipt
  /// object (older shape) is read as a list of one.
  static List<ExtractedReceipt> parseAll(String jsonText) {
    final j = jsonDecode(jsonText) as Map<String, dynamic>;
    final list = j['receipts'];
    if (list is List) {
      return [for (final e in list.whereType<Map<String, dynamic>>()) _fromMap(e, jsonEncode(e))];
    }
    return [_fromMap(j, jsonText)];
  }

  /// The first receipt in a response.
  factory ExtractedReceipt.parse(String jsonText) {
    final all = parseAll(jsonText);
    if (all.isEmpty) throw const FormatException('No receipt in the response');
    return all.first;
  }

  static ExtractedReceipt _fromMap(Map<String, dynamic> j, String jsonText) {
    const kinds = {'receipt', 'invoice', 'payment', 'other'};
    final k = (j['kind'] ?? '').toString().toLowerCase();
    return ExtractedReceipt(
      kind: kinds.contains(k) ? k : (j['is_receipt'] == false ? 'other' : 'receipt'),
      merchant: (j['merchant'] ?? '').toString().trim(),
      date: DateTime.tryParse((j['date'] ?? '').toString()),
      currency: (j['currency'] ?? '').toString().trim().toUpperCase(),
      items: ((j['items'] as List?) ?? const [])
          .map((e) => ExtractedItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      subtotal: _num(j['subtotal']),
      taxes: ((j['taxes'] as List?) ?? const [])
          .map((e) => ExtractedTax.fromJson(e as Map<String, dynamic>))
          .toList(),
      tip: _num(j['tip']),
      discount: _num(j['discount']),
      discountBeforeTax: (j['discount_timing'] ?? '').toString() == 'before_tax',
      invoiceNumber: (j['invoice_number'] ?? '').toString().trim(),
      total: _num(j['total']),
      paymentMethod: (j['payment_method'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      confidence: _num(j['confidence'], 0.5),
      notes: (j['notes'] ?? '').toString(),
      rawJson: jsonText,
    );
  }

  /// Problems a person should look at before trusting the numbers.
  /// [fallbackDate] is the photo's own date, used when none is printed.
  List<String> validate({bool hasFallbackDate = false}) {
    final issues = <String>[];
    if (!isReceipt) issues.add("This doesn't look like a receipt or payment.");
    if (total <= 0) issues.add('No total found.');
    if (date == null) {
      issues.add(
        hasFallbackDate
            ? 'No date printed. Using the date the image was taken.'
            : 'No date found. Using today.',
      );
    }
    if (currency.length != 3) issues.add('Currency unclear.');
    final itemsSum = items.fold<double>(0, (s, i) => s + i.amount);
    // A discount taken before tax may already be out of the printed subtotal.
    final netOfDiscount = discount > 0 && _close(itemsSum - discount, subtotal);
    if (items.isNotEmpty && subtotal > 0 && !_close(itemsSum, subtotal) && !netOfDiscount) {
      issues.add(
        "Items add up to ${itemsSum.toStringAsFixed(2)}, "
        "but the subtotal says ${subtotal.toStringAsFixed(2)}.",
      );
    }
    final base = subtotal > 0 ? subtotal : itemsSum;
    if (base > 0 && total > 0) {
      // Before or after tax, the arithmetic is the same unless the subtotal
      // was printed after the discount; tax-inclusive receipts list tax
      // inside the subtotal.
      final less = netOfDiscount ? 0 : discount;
      final candidates = [base + taxTotal + tip - less, base + tip - less];
      if (!candidates.any((c) => _close(c, total))) {
        issues.add(
          "Subtotal, tax and tip don't add up to the total of "
          "${total.toStringAsFixed(2)}.",
        );
      }
    }
    if (confidence < 0.6) issues.add('Low confidence reading. The photo may be blurry or too small: check the details, or retake it closer in good light.');
    return issues;
  }

  static bool _close(double a, double b) {
    final tol = (b.abs() * 0.01).clamp(0.02, double.infinity);
    return (a - b).abs() <= tol;
  }
}

double _num(Object? v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.replaceAll(',', '')) ?? fallback;
  return fallback;
}

/// JSON Schema shared by the Claude and OpenAI structured-output calls.
/// Every property is required and objects are closed, as strict mode needs.
Map<String, dynamic> receiptJsonSchema(List<String> categoryNames) => {
  'type': 'object',
  'additionalProperties': false,
  'required': ['receipts'],
  'properties': {
    'receipts': {'type': 'array', 'items': _oneReceiptSchema(categoryNames)},
  },
};

Map<String, dynamic> _oneReceiptSchema(List<String> categoryNames) {
  final cat = {'type': 'string', 'enum': categoryNames};
  return {
    'type': 'object',
    'additionalProperties': false,
    'required': [
      'kind',
      'merchant',
      'date',
      'currency',
      'items',
      'subtotal',
      'taxes',
      'tip',
      'discount',
      'discount_timing',
      'invoice_number',
      'total',
      'payment_method',
      'category',
      'confidence',
      'notes',
    ],
    'properties': {
      'kind': {
        'type': 'string',
        'enum': ['receipt', 'invoice', 'payment', 'other'],
      },
      'merchant': {'type': 'string'},
      'date': {'type': 'string', 'description': 'YYYY-MM-DD, or empty if unknown'},
      'currency': {'type': 'string', 'description': 'ISO 4217 code, e.g. USD'},
      'items': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'required': ['name', 'quantity', 'unit_price', 'amount', 'category'],
          'properties': {
            'name': {'type': 'string'},
            'quantity': {'type': 'number'},
            'unit_price': {'type': 'number'},
            'amount': {'type': 'number', 'description': 'Line total after line discounts'},
            'category': cat,
          },
        },
      },
      'subtotal': {'type': 'number'},
      'taxes': {
        'type': 'array',
        'items': {
          'type': 'object',
          'additionalProperties': false,
          'required': ['label', 'rate_percent', 'amount'],
          'properties': {
            'label': {'type': 'string'},
            'rate_percent': {'type': 'number', 'description': '0 if not printed'},
            'amount': {'type': 'number'},
          },
        },
      },
      'tip': {'type': 'number'},
      'discount': {'type': 'number', 'description': 'Receipt-level discounts, positive number'},
      'discount_timing': {
        'type': 'string',
        'enum': ['before_tax', 'after_tax'],
        'description': 'Whether the discount came off before tax/service charge was worked out',
      },
      'invoice_number': {'type': 'string', 'description': 'Receipt, invoice, order or transaction number, or empty'},
      'total': {'type': 'number'},
      'payment_method': {'type': 'string'},
      'category': cat,
      'confidence': {'type': 'number', 'description': '0 to 1'},
      'notes': {'type': 'string'},
    },
  };
}

String extractionPrompt({required List<String> categoryNames, required String baseCurrency}) =>
    '''
You read receipts, invoices and payment confirmations and return them as JSON matching the schema.

What counts:
- receipt: a till or online-order receipt.
- invoice: a bill or invoice.
- payment: a confirmation of money sent or paid, such as a bank transfer, PayNow, PayLah, Wise, card or e-wallet screenshot. These have no items. merchant is the recipient or payee, total is the amount sent or paid (not the balance), date is the transfer or payment date, payment_method is the account or card it was paid from.
- other: anything else. Return one entry with kind "other" and zeros.

How many:
- Return one entry in "receipts" per separate receipt, invoice or payment. A photo can hold several receipts side by side, and a PDF can hold several receipts, one or more pages each.
- Split only when there is a separate merchant, total or date. One invoice that runs over several pages is one entry.
- Order the entries as they appear (top to bottom, left to right, page order).

For each entry:
- items: every purchased line, in printed order. amount is the line total actually charged. Leave out tax, tip, subtotal and total lines. Empty for payments.
- taxes: each tax line printed (GST, VAT, sales tax; a service charge counts as tax only if labelled tax). If tax is only stated as "included", still list it with its amount.
- subtotal: printed subtotal; if none, the sum of items. For payments, the same as total.
- discount: receipt-level discounts as a positive number, 0 if none. Government subsidies and vouchers count as discounts, because the payer didn't pay them: CHAS, Pioneer or Merdeka Generation subsidies, CDC vouchers, SG60 or Climate vouchers, Medifund, and similar schemes in any country. Add them to discount and leave them out of total. Name each one in payment_method with its amount. Cash, cards, NETS, e-wallets, gift cards bought with the payer's own money, and Medisave are payments, not discounts.
- discount_timing: "before_tax" when the discount comes off the items before tax or service charge is worked out (the tax is on the discounted amount, often shown as items, discount, subtotal, then service charge and GST). "after_tax" when it comes off after tax (vouchers, subsidies, payment discounts), or when there is no discount.
- subtotal with a before-tax discount: the printed subtotal as it is, whether it is before or after the discount.
- invoice_number: the receipt, invoice, bill, order or transaction number as printed (for example "INV-10234" or "Receipt #5521"; for payments, the transaction or reference ID). Leave out labels like "No." and "#". Empty if none.
- total: what the payer actually paid after all discounts, subsidies and vouchers (for example, a bill of 52.32 with a CHAS subsidy of 18.50 has total 33.82).
- currency: ISO 4217 code from symbols, text or the merchant's country. If it cannot be told, use $baseCurrency.
- date: as YYYY-MM-DD. Look for it anywhere, including small print near the top or a status line ("on 16 Nov 2026"). Empty string if not shown; do not guess.
- category: the best fit from: ${categoryNames.join(', ')}. Give each item its own category too. Transfers to a person with no clear purpose go in the closest fit, or "Other" if listed.
- Use 0 or empty strings for anything not shown. Never invent items or amounts.
- confidence: how sure you are of the total, 0 to 1. Lower it for blurry, cut-off, low-resolution or handwritten images. Still return whatever you can read; never return kind "other" just because the image is blurry.
- notes: one short sentence on anything unclear, or empty.
''';
