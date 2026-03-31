import 'package:syntax_tree/syntax_tree.dart';
import 'package:syntax_tree/expression.dart';
import 'package:test/test.dart';

void main() {
  group('Empty SyntaxTree', () {
    test('SyntaxTree should be empty', () {
      final tree = SyntaxTree();

      tree.clear();

      expect(tree.root, null);
    });

    test('Expression should be added to SyntaxTree as root', () {
      final tree = SyntaxTree();
      final expression = Expression();

      tree.addExpression(Expression);

      expect(tree.root, expression);
    });

    test('function getErrorExpressions should return null', () {
      final tree = SyntaxTree();
      final errors = tree.getErrorExpresions();

      expect(errors, null);
    });
    test('function getLeafExpressions should return null', () {
      final tree = SyntaxTree();
      final leaves = tree.getLeafExpressions();

      expect(leaves, null);
    });
  });
}
