import 'package:syntax_tree/expression.dart';
import 'package:test/test.dart';

void main() {
  group('Tests for Expression: ', () {
    test('Default constructor without parameters', () {
      final expr = Expression();

      expect(expr.parent, isNull);
      expect(expr.error, equals(''));
      expect(expr.value, equals(0));
      expect(expr.precision, equals(0));
    });

    test('Constructor with parameters', () {
      final parent = Expression();
      final expr = Expression(
        parent: parent,
        error: 'Err',
        value: 67,
        precision: 10,
      );

      expect(expr.parent, same(parent));
      expect(expr.error, equals('Err'));
      expect(expr.value, equals(67));
      expect(expr.precision, equals(10));
    });

    test('Constructor with null parameters', () {
      final expr = Expression(
        parent: null,
        error: null,
        value: null,
        precision: null,
      );

      expect(expr.parent, isNull);
      expect(expr.error, isNull);
      expect(expr.value, isNull);
      expect(expr.precision, isNull);
    });
  });
}
