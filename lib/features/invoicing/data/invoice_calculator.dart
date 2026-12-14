//lib/features/invoicing/data/invoice_calculator.dart

import '../../../core/network/api_exception.dart';
import 'invoice.dart';

/// Port literal de `calculateInvoiceDraft` (backend). Aritmética entera con BigInt
/// en centavos de COP y redondeo half-even: no usar double para dinero.
final _rateScale = BigInt.from(10000);
final _hundred = BigInt.from(100);
final _maxMoney = BigInt.parse('99999999999999');
final _maxQuantity = BigInt.parse('999999999999');
const _allowedTaxes = {'01', '03', '04'};
final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

typedef _Tax = ({String code, String rate, BigInt amount});

BigInt _quantity(Object? v, String label) {
  if (v is! String || !RegExp(r'^\d+$').hasMatch(v)) {
    throw ApiException('$label debe ser un número entero, sin decimales');
  }
  final q = BigInt.parse(v);
  if (q < BigInt.one || q > _maxQuantity) {
    throw ApiException('$label debe estar entre 1 y 999999999999');
  }
  return q;
}

BigInt _scaled(
  Object? v,
  int digits,
  String label, {
  BigInt? max,
  bool allowZero = true,
}) {
  if (v is! String || !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(v)) {
    throw ApiException('$label debe ser una cadena decimal positiva');
  }
  final parts = v.split('.');
  final fraction = parts.length > 1 ? parts[1] : '';
  if (fraction.length > digits) {
    throw ApiException('$label admite máximo $digits decimales');
  }
  final frac = (fraction + '0' * digits).substring(0, digits);
  final scaled =
      BigInt.parse(parts[0]) * BigInt.from(10).pow(digits) + BigInt.parse(frac);
  if ((!allowZero && scaled <= BigInt.zero) || (max != null && scaled > max)) {
    throw ApiException('$label está fuera del rango permitido');
  }
  return scaled;
}

BigInt _roundHalfEven(BigInt numerator, BigInt denominator) {
  final q = numerator ~/ denominator;
  final twice = (numerator % denominator) * BigInt.two;
  if (twice < denominator) return q;
  if (twice > denominator) return q + BigInt.one;
  return q.isEven ? q : q + BigInt.one;
}

String _cents(BigInt c) {
  final abs = c.abs();
  final sign = c.isNegative ? '-' : '';
  return '$sign${abs ~/ _hundred}.${(abs % _hundred).toString().padLeft(2, '0')}';
}

String _text(Object? v, String label, int max, {bool required = true}) {
  if (v is! String) {
    if (!required && v == null) return '';
    throw ApiException('$label es obligatorio');
  }
  final n = v.trim();
  if ((n.isEmpty && required) || n.length > max) {
    throw ApiException('$label es obligatorio y admite máximo $max caracteres');
  }
  return n;
}

List<_Tax> _taxes(Object? taxes, BigInt lineBase, int index) {
  if (taxes == null) return const [];
  if (taxes is! List || taxes.length > 4) {
    throw ApiException(
      'items[$index].taxes debe ser una lista de máximo 4 impuestos',
    );
  }
  final seen = <String>{};
  final out = <_Tax>[];
  for (var j = 0; j < taxes.length; j++) {
    final tax = taxes[j];
    final code = _text(
      tax is Map ? tax['code'] : null,
      'items[$index].taxes[$j].code',
      2,
    );
    if (!_allowedTaxes.contains(code)) {
      throw ApiException(
        'El código de impuesto $code no está habilitado en este borrador',
      );
    }
    if (!seen.add(code)) {
      throw ApiException('Impuesto $code duplicado en items[$index]');
    }
    // La tarifa es un porcentaje ("19.00"); se aplica sobre centavos y se redondea half-even.
    final rate = _scaled(
      (tax as Map)['rate'],
      2,
      'items[$index].taxes[$j].rate',
      max: BigInt.from(10000),
    );
    final amount = _roundHalfEven(lineBase * rate, _rateScale);
    out.add((
      code: code,
      rate:
          '${rate ~/ _hundred}.${(rate % _hundred).toString().padLeft(2, '0')}',
      amount: amount,
    ));
  }
  return out;
}

Map<String, dynamic> calculateInvoice(
  Map<String, dynamic> input,
  Issuer issuer,
) {
  final buyerIn = input['buyer'];
  if (buyerIn is! Map) {
    throw const ApiException('Los datos del comprador son obligatorios');
  }
  final buyer = {
    'documentType': _text(
      buyerIn['documentType'],
      'Tipo de documento del comprador',
      3,
    ),
    'documentNumber': _text(
      buyerIn['documentNumber'],
      'Documento del comprador',
      30,
    ),
    'name': _text(buyerIn['name'], 'Nombre del comprador', 200),
    'email': _text(
      buyerIn['email'],
      'Correo del comprador',
      254,
      required: false,
    ),
    'address': _text(
      buyerIn['address'],
      'Dirección del comprador',
      200,
      required: false,
    ),
  };
  if (issuer.personType != 'natural_person' ||
      !RegExp(r'^\d{1,15}$').hasMatch(issuer.nit)) {
    throw const ApiException(
      'El emisor debe estar configurado como persona natural con un NIT válido',
    );
  }
  final email = buyer['email']!;
  if (email.isNotEmpty && !_emailRe.hasMatch(email)) {
    throw const ApiException('El correo del comprador no es válido');
  }

  final issueDate = input['issueDate'];
  if (issueDate is! String ||
      !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(issueDate)) {
    throw const ApiException('issueDate debe usar el formato YYYY-MM-DD');
  }
  final parsed = DateTime.tryParse('${issueDate}T00:00:00Z');
  if (parsed == null ||
      parsed.toIso8601String().substring(0, 10) != issueDate) {
    throw const ApiException('issueDate no es una fecha válida');
  }
  final issueTime = input['issueTime'];
  if (issueTime is! String ||
      !RegExp(r'^\d{2}:\d{2}:\d{2}(?:[-+]\d{2}:\d{2})?$').hasMatch(issueTime)) {
    throw const ApiException(
      'issueTime debe incluir hora y zona horaria, por ejemplo 14:30:00-05:00',
    );
  }

  final rawItems = input['items'];
  if (rawItems is! List || rawItems.isEmpty || rawItems.length > 100) {
    throw const ApiException('La factura debe tener entre 1 y 100 conceptos');
  }

  var subtotal = BigInt.zero, discounts = BigInt.zero, totalTax = BigInt.zero;
  final taxTotals = <String, _Tax>{};
  final items = <Map<String, dynamic>>[];
  for (var i = 0; i < rawItems.length; i++) {
    final n = i + 1;
    final item = rawItems[i];
    if (item is! Map) {
      throw ApiException(
        'Descripción del concepto $n es obligatorio y admite máximo 500 caracteres',
      );
    }
    final description = _text(
      item['description'],
      'Descripción del concepto $n',
      500,
    );
    final quantity = _quantity(item['quantity'], 'Cantidad del concepto $n');
    final unitPrice = _scaled(
      item['unitPrice'],
      2,
      'Precio unitario del concepto $n',
      max: _maxMoney,
    );
    final discount = _scaled(
      item['discount'] ?? '0',
      2,
      'Descuento del concepto $n',
      max: _maxMoney,
    );
    final gross = unitPrice * quantity;
    if (discount > gross) {
      throw ApiException('El descuento del concepto $n supera su valor bruto');
    }
    final lineBase = gross - discount;
    final taxes = _taxes(item['taxes'], lineBase, i);
    final lineTax = taxes.fold<BigInt>(BigInt.zero, (s, t) => s + t.amount);

    subtotal += lineBase;
    discounts += discount;
    totalTax += lineTax;
    for (final t in taxes) {
      final key = '${t.code}:${t.rate}';
      final prev = taxTotals[key];
      taxTotals[key] = (
        code: t.code,
        rate: t.rate,
        amount: (prev?.amount ?? BigInt.zero) + t.amount,
      );
    }

    items.add({
      'description': description,
      'quantity': quantity.toString(),
      'unitPrice': _cents(unitPrice),
      'grossAmount': _cents(gross),
      'discount': _cents(discount),
      'taxableAmount': _cents(lineBase),
      'taxes': [
        for (final t in taxes)
          {'code': t.code, 'rate': t.rate, 'amount': _cents(t.amount)},
      ],
      'total': _cents(lineBase + lineTax),
    });
  }

  return {
    'currency': 'COP',
    'issueDate': issueDate,
    'issueTime': issueTime,
    'issuer': issuer.toJson(),
    'buyer': buyer,
    'items': items,
    'totals': {
      'subtotal': _cents(subtotal),
      'discounts': _cents(discounts),
      'taxes': [
        for (final t in taxTotals.values)
          {'code': t.code, 'rate': t.rate, 'amount': _cents(t.amount)},
      ],
      'taxTotal': _cents(totalTax),
      'payable': _cents(subtotal + totalTax),
    },
    'status': 'draft',
    'electronic': false,
  };
}
