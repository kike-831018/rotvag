//test/invoice_calculator_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:rotvag/core/network/api_exception.dart';
import 'package:rotvag/features/invoicing/data/invoice.dart';
import 'package:rotvag/features/invoicing/data/invoice_calculator.dart';

final issuer = Issuer.fromConfig({
  'personType': 'natural_person',
  'nit': '123456789',
  'verificationDigit': '1',
  'legalName': 'X',
});

Map<String, dynamic> base(List<Map<String, dynamic>> items) => {
  'buyer': {
    'documentType': '13',
    'documentNumber': '1',
    'name': 'Ana',
    'email': '',
    'address': '',
  },
  'issueDate': '2026-12-11',
  'issueTime': '10:00:00-05:00',
  'items': items,
};

Map<String, dynamic> item(
  String q,
  String p, {
  String d = '0',
  List<Map<String, String>> taxes = const [],
}) => {
  'description': 'a',
  'quantity': q,
  'unitPrice': p,
  'discount': d,
  'taxes': taxes,
};

Map totals(Map<String, dynamic> r) => r['totals'] as Map;

void main() {
  test('IVA 19 % sobre 3 x 100.00', () {
    final r = calculateInvoice(
      base([
        item(
          '3',
          '100.00',
          taxes: [
            {'code': '01', 'rate': '19.00'},
          ],
        ),
      ]),
      issuer,
    );
    expect(totals(r)['taxTotal'], '57.00');
    expect(totals(r)['payable'], '357.00');
  });

  test('half-even: 2.5 centavos baja a 2 y 7.5 sube a 8', () {
    var r = calculateInvoice(
      base([
        item(
          '1',
          '0.05',
          taxes: [
            {'code': '01', 'rate': '50.00'},
          ],
        ),
      ]),
      issuer,
    );
    expect(totals(r)['taxTotal'], '0.02');
    r = calculateInvoice(
      base([
        item(
          '1',
          '0.15',
          taxes: [
            {'code': '01', 'rate': '50.00'},
          ],
        ),
      ]),
      issuer,
    );
    expect(totals(r)['taxTotal'], '0.08');
  });

  test('descuento y dos impuestos', () {
    final r = calculateInvoice(
      base([
        item(
          '2',
          '1999.99',
          d: '100.50',
          taxes: [
            {'code': '04', 'rate': '8.00'},
            {'code': '03', 'rate': '0.96'},
          ],
        ),
      ]),
      issuer,
    );
    expect(totals(r)['subtotal'], '3899.48');
    expect(totals(r)['discounts'], '100.50');
    expect(totals(r)['taxTotal'], '349.40');
    expect(totals(r)['payable'], '4248.88');
  });

  test('varios conceptos acumulan por línea', () {
    final r = calculateInvoice(
      base([
        item(
          '1',
          '10.00',
          taxes: [
            {'code': '01', 'rate': '19.00'},
          ],
        ),
        item(
          '5',
          '3.33',
          d: '0.01',
          taxes: [
            {'code': '01', 'rate': '19.00'},
          ],
        ),
      ]),
      issuer,
    );
    expect(totals(r)['subtotal'], '26.64');
    expect(totals(r)['taxTotal'], '5.06');
    expect(totals(r)['payable'], '31.70');
  });

  test('validaciones con los mensajes del backend', () {
    expect(
      () => calculateInvoice(base([item('1.5', '1')]), issuer),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Cantidad del concepto 1 debe ser un número entero, sin decimales',
        ),
      ),
    );
    expect(
      () => calculateInvoice(base([item('1', '1.234')]), issuer),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Precio unitario del concepto 1 admite máximo 2 decimales',
        ),
      ),
    );
    expect(
      () => calculateInvoice(base([item('1', '5', d: '6')]), issuer),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'El descuento del concepto 1 supera su valor bruto',
        ),
      ),
    );
  });
}
