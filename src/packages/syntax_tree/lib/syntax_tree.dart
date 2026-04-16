import 'dart:collection';

import 'package:flutter/widgets.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';

class SyntaxTree {
  Expression? root;

  SyntaxTree([this.root]);

  /// Clears the syntax tree by setting the root to null.
  void clear() {
    root = null;
  }

  void _replaceNode(Expression oldNode, Expression newNode) {
    if (identical(oldNode, newNode)) {
      return;
    }

    final parent = oldNode.parent;

    newNode.parent = parent;
    oldNode.parent = newNode;

    if (newNode is BinaryExpression) {
      newNode.leftArg = oldNode;
    } else if (newNode is UnaryExpression) {
      newNode.arg = oldNode;
    }

    if (parent == null) {
      root = newNode;
    } else if (parent is BinaryExpression) {
      if (identical(parent.leftArg, oldNode)) {
        parent.leftArg = newNode;
      } else if (identical(parent.rightArg, oldNode)) {
        parent.rightArg = newNode;
      }
    } else if (parent is UnaryExpression) {
      if (identical(parent.arg, oldNode)) {
        parent.arg = newNode;
      }
    }
  }

  /// Adds an expression to the syntax tree. If the tree is empty, the
  /// expression becomes the root.
  void _addTreeExpression(Expression? target, Expression expr) {
    if (target == null) {
      root = expr;
      return;
    }

    if (target is BinaryExpression) {
      if (target.rightArg == null) {
        expr.parent = target;
        target.rightArg = expr;
      } else {
        _replaceNode(target, expr);
      }
    } else if (target is UnaryExpression) {
      if (target.arg == null) {
        expr.parent = target;
        target.arg = expr;
      } else {
        _replaceNode(target, expr);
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
    clear();

    String buffer = '';
    final queue = Queue<Expression>();
    Expression? target;

    void pushBufferToQueue() {
      if (buffer.isEmpty) return;
      queue.add(_parseBuffer(buffer));
      buffer = '';
    }

    void attachBufferToTarget() {
      if (buffer.isEmpty) return;
      _addTreeExpression(target, _parseBuffer(buffer));
      buffer = '';
    }

    for (int idx = 0; idx < equation.length; idx++) {
      switch (equation[idx]) {
        case '(':
          {
            if (buffer.isNotEmpty) {
              final expr = _parseBuffer(buffer);
              buffer = '';

              if (expr is UnaryExpression) {
                _addTreeExpression(target, expr);
                target = expr;
              } else {
                queue.add(expr);
              }
            }
            break;
          }

        case ')':
        case '}':
          {
            if (buffer.isNotEmpty) {
              attachBufferToTarget();
            } else if (queue.isNotEmpty) {
              _addTreeExpression(target, queue.removeLast());
            }

            target = target?.parent;
            break;
          }

        case '{':
          {
            // In your serialized format this is just a grouping marker.
            break;
          }

        case ' ':
          {
            pushBufferToQueue();
            break;
          }

        case '+':
          {
            pushBufferToQueue();

            if (queue.isNotEmpty) {
              final expr = AddExpression(leftArg: queue.removeLast());
              _addTreeExpression(target, expr);
              target = expr;
            }
            break;
          }

        case '*':
          {
            pushBufferToQueue();

            if (queue.isNotEmpty) {
              final expr = MulExpression(leftArg: queue.removeLast());
              _addTreeExpression(target, expr);
              target = expr;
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

    if (buffer.isNotEmpty) {
      final expr = _parseBuffer(buffer);

      if (root == null) {
        root = expr;
      } else {
        _addTreeExpression(target, expr);
      }
    } else if (root == null && queue.isNotEmpty) {
      root = queue.removeLast();
    }
  }

  String toTreeString() {
    if (root == null) {
      return '<empty tree>';
    }

    final lines = <String>['root: ${_expressionLabel(root!)}'];

    _writeChildren(root!, lines, '');
    return lines.join('\n');
  }

  void printTree() {
    for (final line in toTreeString().split('\n')) {
      debugPrint(line);
    }
  }

  void _writeChildren(Expression node, List<String> lines, String prefix) {
    final children = <MapEntry<String, Expression?>>[];

    if (node is BinaryExpression) {
      children
        ..add(MapEntry('left', node.leftArg))
        ..add(MapEntry('right', node.rightArg));
    } else if (node is UnaryExpression) {
      children.add(MapEntry('arg', node.arg));
    }

    for (int i = 0; i < children.length; i++) {
      final child = children[i];
      final isLast = i == children.length - 1;
      final connector = isLast ? '└── ' : '├── ';

      if (child.value == null) {
        lines.add('$prefix$connector${child.key}: null');
        continue;
      }

      lines.add(
        '$prefix$connector${child.key}: ${_expressionLabel(child.value!)}',
      );

      _writeChildren(child.value!, lines, '$prefix${isLast ? '    ' : '│   '}');
    }
  }

  String _expressionLabel(Expression expr) {
    if (expr is LiteralExpression) {
      return 'Literal(${expr.equationForm})';
    }

    if (expr is AddExpression) {
      return 'Add(+)';
    }

    if (expr is MulExpression) {
      return 'Mul(*)';
    }

    if (expr is FactExpression) {
      return 'Fact(!)';
    }

    return expr.runtimeType.toString();
  }
}
