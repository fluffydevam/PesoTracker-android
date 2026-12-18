import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatPesos', () {
    test('formats centavos as Philippine pesos', () {
      expect(formatPesos(0), '₱0.00');
      expect(formatPesos(5), '₱0.05');
      expect(formatPesos(125050), '₱1,250.50');
      expect(formatPesos(100000000), '₱1,000,000.00');
      expect(formatPesos(99999999999), '₱999,999,999.99');
    });

    test('handles negative amounts and optional plus signs', () {
      expect(formatPesos(-125050), '-₱1,250.50');
      expect(formatPesos(-5), '-₱0.05');
      expect(formatPesos(125050, showPlusSign: true), '+₱1,250.50');
      expect(formatPesos(0, showPlusSign: true), '₱0.00');
      expect(formatPesos(-125050, showPlusSign: true), '-₱1,250.50');
    });
  });

  group('parsePesoToCentavos', () {
    test('parses whole amounts and decimal amounts exactly', () {
      expect(parsePesoToCentavos('50'), 5000);
      expect(parsePesoToCentavos('50.5'), 5050);
      expect(parsePesoToCentavos('50.05'), 5005);
      expect(parsePesoToCentavos(' 1250.50 '), 125050);
      expect(parsePesoToCentavos('0.01'), 1);
      expect(parsePesoToCentavos('0'), 0);
      expect(parsePesoToCentavos('999999999.99'), maxAmountCentavos);
    });

    test('rejects invalid input and amounts above the limit', () {
      expect(parsePesoToCentavos(''), isNull);
      expect(parsePesoToCentavos('   '), isNull);
      expect(parsePesoToCentavos('abc'), isNull);
      expect(parsePesoToCentavos('-5'), isNull);
      expect(parsePesoToCentavos('1,000'), isNull);
      expect(parsePesoToCentavos('12.345'), isNull);
      expect(parsePesoToCentavos('.50'), isNull);
      expect(parsePesoToCentavos('12.'), isNull);
      expect(parsePesoToCentavos('1000000000'), isNull);
      expect(parsePesoToCentavos('999999999.999'), isNull);
    });
  });

  group('centavosToInput', () {
    test('converts centavos back into editable text', () {
      expect(centavosToInput(125050), '1250.50');
      expect(centavosToInput(5000), '50.00');
      expect(centavosToInput(5), '0.05');
      expect(centavosToInput(0), '0.00');
      expect(centavosToInput(-5050), '-50.50');
    });
  });

  group('PesoAmountInputFormatter', () {
    const formatter = PesoAmountInputFormatter();

    TextEditingValue edit(String text) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );

    test('accepts digits with up to two decimal places', () {
      expect(formatter.formatEditUpdate(edit(''), edit('1')).text, '1');
      expect(
        formatter.formatEditUpdate(edit('12.3'), edit('12.34')).text,
        '12.34',
      );
      expect(
        formatter.formatEditUpdate(edit('12.34'), edit('123456789.99')).text,
        '123456789.99',
      );
      expect(formatter.formatEditUpdate(edit('12.34'), edit('')).text, '');
    });

    test('rejects letters, negatives, extra decimals, and long numbers', () {
      expect(formatter.formatEditUpdate(edit('12'), edit('12a')).text, '12');
      expect(formatter.formatEditUpdate(edit('12'), edit('12.345')).text, '12');
      expect(formatter.formatEditUpdate(edit('12'), edit('12.3.4')).text, '12');
      expect(formatter.formatEditUpdate(edit('12'), edit('-12')).text, '12');
      expect(formatter.formatEditUpdate(edit('12'), edit('1,000')).text, '12');
      expect(
        formatter.formatEditUpdate(edit('123456789'), edit('1234567890')).text,
        '123456789',
      );
    });
  });
}
