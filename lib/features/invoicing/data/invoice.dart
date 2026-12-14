//lib/features/invoicing/data/invoice.dart

String _s(Object? v, [String d = '']) => v == null ? d : '$v';
Map<String, dynamic> _m(Object? v) =>
    v is Map<String, dynamic> ? v : <String, dynamic>{};
List<Map<String, dynamic>> _l(Object? v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];

String displayQuantity(String v) => v.replaceAll(RegExp(r'\.0+$'), '');

class Issuer {
  const Issuer({
    required this.personType,
    required this.nit,
    required this.verificationDigit,
    required this.legalName,
    required this.address,
    required this.email,
    required this.phone,
    required this.complete,
  });
  final String personType,
      nit,
      verificationDigit,
      legalName,
      address,
      email,
      phone;
  final bool complete;

  factory Issuer.fromJson(Map<String, dynamic> j) => Issuer(
    personType: _s(j['personType']),
    nit: _s(j['nit']),
    verificationDigit: _s(j['verificationDigit']),
    legalName: _s(j['legalName']),
    address: _s(j['address']),
    email: _s(j['email']),
    phone: _s(j['phone']),
    complete: j['complete'] == true,
  );

  /// Perfil guardado en Firestore (`config/issuer`). Sanea los datos igual que `getIssuerProfile()`.
  factory Issuer.fromConfig(Map<String, dynamic>? c) {
    String t(String key) => _s(c?[key]).trim();
    final personType = t('personType').isEmpty
        ? 'natural_person'
        : t('personType');
    final nit = t('nit');
    final dv = t('verificationDigit');
    final name = t('legalName');
    final email = t('email');
    final nitValid = RegExp(r'^\d{1,15}$').hasMatch(nit);
    final dvValid = RegExp(r'^\d$').hasMatch(dv);
    final nameValid = name.isNotEmpty && name.length <= 200;
    String cut(String s, int n) => s.length > n ? s.substring(0, n) : s;
    return Issuer(
      personType: personType,
      nit: nitValid ? nit : '',
      verificationDigit: dvValid ? dv : '',
      legalName: nameValid ? name : '',
      address: cut(t('address'), 240),
      email: RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ? email : '',
      phone: cut(t('phone'), 40),
      complete:
          personType == 'natural_person' && nitValid && dvValid && nameValid,
    );
  }

  Map<String, dynamic> toJson() => {
    'personType': personType,
    'nit': nit,
    'verificationDigit': verificationDigit,
    'legalName': legalName,
    'address': address,
    'email': email,
    'phone': phone,
    'complete': complete,
  };

  String get summary => [
    'Responsable: ${legalName.isEmpty ? 'Nombre pendiente' : legalName}',
    'NIT: ${nit.isEmpty ? 'Pendiente' : nit}${verificationDigit.isEmpty ? '' : '-$verificationDigit'}',
    address,
    email,
    phone,
  ].where((l) => l.isNotEmpty).join('\n');
}

class InvoiceTax {
  const InvoiceTax(this.code, this.rate, this.amount);
  final String code, rate, amount;
}

class InvoiceItem {
  const InvoiceItem({
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.total,
    required this.taxes,
  });
  final String description, quantity, unitPrice, total;
  final List<InvoiceTax> taxes;

  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
    description: _s(j['description']),
    quantity: _s(j['quantity']),
    unitPrice: _s(j['unitPrice']),
    total: _s(j['total']),
    taxes: _l(j['taxes'])
        .map((t) => InvoiceTax(_s(t['code']), _s(t['rate']), _s(t['amount'])))
        .toList(),
  );

  String get taxDescription => taxes.isEmpty
      ? 'No aplica'
      : taxes.map((t) => '${t.code} (${t.rate}%) · COP ${t.amount}').join(', ');
}

class InvoiceBuyer {
  const InvoiceBuyer({
    required this.documentType,
    required this.documentNumber,
    required this.name,
    required this.email,
    required this.address,
  });
  final String documentType, documentNumber, name, email, address;

  factory InvoiceBuyer.fromJson(Map<String, dynamic> j) => InvoiceBuyer(
    documentType: _s(j['documentType']),
    documentNumber: _s(j['documentNumber']),
    name: _s(j['name']),
    email: _s(j['email']),
    address: _s(j['address']),
  );
}

class InvoiceTotals {
  const InvoiceTotals({
    required this.subtotal,
    required this.discounts,
    required this.taxTotal,
    required this.payable,
  });
  final String subtotal, discounts, taxTotal, payable;

  factory InvoiceTotals.fromJson(Map<String, dynamic> j) => InvoiceTotals(
    subtotal: _s(j['subtotal'], '0'),
    discounts: _s(j['discounts'], '0'),
    taxTotal: _s(j['taxTotal'], '0'),
    payable: _s(j['payable'], '0'),
  );
}

class Invoice {
  const Invoice({
    required this.issueDate,
    required this.issueTime,
    required this.buyer,
    required this.items,
    required this.totals,
    this.issuer,
    this.cufe = '',
  });
  final String issueDate, issueTime;
  final String cufe;
  final Issuer? issuer;
  final InvoiceBuyer buyer;
  final List<InvoiceItem> items;
  final InvoiceTotals totals;

  /// Hora de pared para Colombia en formato de 24 horas, sin sufijo horario.
  String get colombiaLocalTime {
    final rawTime = issueTime.trim();
    final hasOffset = RegExp(r'(?:Z|[+-]\d{2}:\d{2})$').hasMatch(rawTime);
    final zonedTime = hasOffset ? rawTime : '$rawTime-05:00';
    final parsed = DateTime.tryParse('${issueDate}T$zonedTime');
    if (parsed == null) return rawTime;
    final local = parsed.toUtc().subtract(const Duration(hours: 5));
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(local.hour)}:${twoDigits(local.minute)}:${twoDigits(local.second)}';
  }

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
    issueDate: _s(j['issueDate']),
    issueTime: _s(j['issueTime']),
    cufe: _s(j['cufe']),
    issuer: j['issuer'] is Map<String, dynamic>
        ? Issuer.fromJson(j['issuer'] as Map<String, dynamic>)
        : null,
    buyer: InvoiceBuyer.fromJson(_m(j['buyer'])),
    items: _l(j['items']).map(InvoiceItem.fromJson).toList(),
    totals: InvoiceTotals.fromJson(_m(j['totals'])),
  );
}

class Delivery {
  const Delivery({
    this.archiveStatus = '',
    this.emailStatus = '',
    this.emailSentAt,
  });
  final String archiveStatus, emailStatus;
  final DateTime? emailSentAt;

  bool get archived => archiveStatus == 'archived';

  factory Delivery.fromJson(Object? raw) {
    final j = _m(raw);
    return Delivery(
      archiveStatus: _s(j['archiveStatus']),
      emailStatus: _s(j['emailStatus']),
      emailSentAt: DateTime.tryParse(_s(j['emailSentAt'])),
    );
  }
}

/// Respuesta de POST /billing/drafts.
class CreatedInvoice {
  const CreatedInvoice({
    required this.id,
    required this.notice,
    required this.paymentMethod,
    required this.invoice,
    required this.delivery,
  });
  final String id, notice, paymentMethod;
  final Invoice invoice;
  final Delivery delivery;

  factory CreatedInvoice.fromJson(Map<String, dynamic> j) => CreatedInvoice(
    id: _s(j['id']),
    notice: _s(j['notice']),
    paymentMethod: _s(j['paymentMethod']),
    invoice: Invoice.fromJson(_m(j['invoice'])),
    delivery: Delivery.fromJson(j['delivery']),
  );
}

/// Fila de GET /billing/drafts.
class DraftSummary {
  const DraftSummary({
    required this.id,
    required this.issueDate,
    required this.buyerName,
    required this.payable,
    required this.status,
    required this.sourceType,
    required this.paymentMethod,
    required this.creatorName,
    required this.buyer,
    required this.items,
    required this.totals,
    required this.delivery,
    this.sourceId,
    this.createdAt,
  });
  final String id,
      issueDate,
      buyerName,
      payable,
      status,
      sourceType,
      paymentMethod,
      creatorName;
  final String? sourceId;
  final InvoiceBuyer buyer;
  final List<InvoiceItem> items;
  final InvoiceTotals totals;
  final Delivery delivery;
  final DateTime? createdAt;

  factory DraftSummary.fromJson(Map<String, dynamic> j) => DraftSummary(
    id: _s(j['id']),
    issueDate: _s(j['issueDate']),
    buyerName: _s(j['buyerName']),
    payable: _s(j['payable'], '0'),
    status: _s(j['status']),
    sourceType: _s(j['sourceType']),
    sourceId: j['sourceId'] as String?,
    paymentMethod: _s(j['paymentMethod']),
    creatorName: _s(j['creatorName']),
    buyer: InvoiceBuyer.fromJson(_m(j['buyer'])),
    items: _l(j['items']).map(InvoiceItem.fromJson).toList(),
    totals: InvoiceTotals.fromJson(_m(j['totals'])),
    delivery: Delivery.fromJson(j['delivery']),
    createdAt: DateTime.tryParse(_s(j['createdAt'])),
  );
}
