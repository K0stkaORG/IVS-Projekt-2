import 'dart:collection';

import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';

class SyntaxTree {
  Expression? root;

  SyntaxTree([this.root]);

  void printTree([Expression? node, int depth = 0]) {
    node ??= root;
    if (node == null) return;

    print('${' ' * depth}${node.runtimeType}: ${node.value?.value}');

    if (node is BinaryExpression) {
      printTree(node.leftArg, depth + 2);
      printTree(node.rightArg, depth + 2);
    } else if (node is UnaryExpression) {
      printTree(node.arg, depth + 2);
    }
  }

  /// Clears the syntax tree by setting the root to null.
  void clear() {
    root = null;
  }

  /// Adds an expression to the syntax tree. If the tree is empty, the
  /// expression becomes the root.
  void _addTreeExpression(Expression? target, Expression expr) {
    if (target == null) {
      target = expr;
    } else {
      if (target is BinaryExpression) {
        if (target.rightArg == null) {
          expr.parent = target;
          target.rightArg = expr;
        } else {
          expr.parent = target.parent;
          target.parent = expr;
          if (expr.runtimeType is BinaryExpression) {
            (expr as BinaryExpression).leftArg = target;
          } else if (expr.runtimeType is UnaryExpression) {
            (expr as UnaryExpression).arg = target;
          }
        }
      } else if (target is UnaryExpression) {
        if (target.arg == null) {
          target.arg = expr;
        } else {
          expr.parent = target.parent;
          target.parent = expr;
          if (expr.runtimeType is BinaryExpression) {
            (expr as BinaryExpression).leftArg = target;
          } else if (expr.runtimeType is UnaryExpression) {
            (expr as UnaryExpression).arg = target;
          }
        }
      }
    }
  }

  Expression _parseBuffer(String buffer) {
    switch (buffer.toLowerCase()) {
      case 'sin':
        return SinExpression();
      case 'cos':
        return CosExpression();
      case 'tan':
        return TanExpression();
      case 'asin':
        return ASinExpression();
      case 'acos':
        return ACosExpression();
      case 'atan':
        return ATanExpression();
      case 'ln':
        return LnExpression();
      case 'abs':
        return AbsExpression();
      default:
        if (buffer.endsWith('!')) {
          return FactExpression(
            arg: LiteralExpression(
              equationForm: buffer.substring(0, buffer.length - 1),
            ),
          );
        } else {
          return LiteralExpression(equationForm: buffer);
        }
    }
  }

  void parseEquation(String equation) {
    String buffer = '';
    final queue = Queue<Expression>();

    Expression? target = root;
    Expression? oldTarget = root;

    for (int idx = 0; idx < equation.length; idx++) {
      switch (equation[idx]) {
        case '(':
          {
            if (buffer.isNotEmpty) {
              queue.add(_parseBuffer(buffer));
              buffer = '';
            } else {
              continue;
            }
            break;
          }

        case ')':
          {
            if (queue.isNotEmpty) {
              Expression expr = queue.removeLast();
              _addTreeExpression(target, expr);
              target = oldTarget;
            } else {
              continue;
            }
            break;
          }

        case '{':
          {
            oldTarget = target;
            target = queue.last;
            break;
          }

        case '}':
        case ' ':
          {
            if (buffer.isNotEmpty) {
              queue.add(_parseBuffer(buffer));
              buffer = '';
            } else {
              continue;
            }
            break;
          }

        case '+':
          {
            if (queue.isNotEmpty) {
              Expression expr = AddExpression(leftArg: queue.removeLast());
              _addTreeExpression(target, expr);
              target = expr;
              oldTarget = target;
            }
            break;
          }

        case '*':
          {
            if (queue.isNotEmpty) {
              Expression expr = MulExpression(leftArg: queue.removeLast());
              _addTreeExpression(target, expr);
              target = expr;
              oldTarget = target;
            }
            break;
          }

        default:
          {
            buffer += equation[idx];
            break;
          }
      }
    }
  }
}
