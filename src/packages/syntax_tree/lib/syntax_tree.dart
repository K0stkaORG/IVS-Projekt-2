import 'dart:collection';

import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';

class SyntaxTree {
  Expression? root;

  SyntaxTree([this.root]);

  /// Clears the syntax tree by setting the root to null.
  void clear() {
    root = null;
  }

  /// Adds an expression to the syntax tree. If the tree is empty, the expression becomes the root.
  void _addTreeExpression(Expression? target, Expression expr) {
      if (target == null) {
          target = expr;
      } else {

      }
  }

  Expression _parseBuffer(String buffer) {
    switch (buffer.toLowerCase()) {
      case "sin":
        return SinExpression();
      case "cos":
        return CosExpression();
      case "tan":
        return TanExpression();
      case "asin":
        return ASinExpression();
      case "acos":
        return ACosExpression();
      case "atan":
        return ATanExpression();
      case "ln":
        return LnExpression();
      case "abs":
        return AbsExpression();
      default:
      if (buffer.endsWith('!')) {
          return FactExpression(arg: LiteralExpression(equationForm: buffer.substring(0, buffer.length - 1)));
      } else {
          return LiteralExpression(equationForm: buffer);
      }
    }
  }

  void parseEquation(String equation) {
    String buffer = "";
    final queue = Queue<Expression>();

    Expression? target;
    Expression? oldTarget;

    for (int idx = 0; idx < equation.length; idx++) {
    switch (equation[idx]) {
        case '(':
            continue;
        case ' ':
          if (buffer.isNotEmpty) {
            queue.add(_parseBuffer(buffer));
            buffer = "";
          }
          break;
        default:
          buffer += equation[idx];
          break;
    }
}
