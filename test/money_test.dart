import 'package:cozy_glass/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats rubles without losing kopecks', () {
    expect(formatMoney(12845000), contains('128'));
    expect(formatMoney(12845000), contains('450'));
    expect(formatMoney(12845000), contains('₽'));
    expect(formatMoney(128450), contains('284,50'));
    expect(formatMoney(-250050), contains('−'));
    expect(formatMoney(-250050), contains('2'));
    expect(formatMoney(-250050), contains('50'));
    expect(formatMoney(100000, signed: true), startsWith('+'));
    expect(formatMoney(0, signed: true), isNot(startsWith('+')));
  });

  test('parses keypad and text input', () {
    expect(parseMoneyInput('2 500'), 250000);
    expect(parseMoneyInput('2500,50'), 250050);
    expect(parseMoneyInput('2.500,50'), 250050);
    expect(parseMoneyInput(''), isNull);
    expect(parseMoneyInput('abc'), isNull);
    expect(parseMoneyInput('10,999'), isNull);
    expect(formatAmountInput('2500,5'), contains('2'));
    expect(formatAmountInput('2500,5'), contains(',5'));
  });
}
