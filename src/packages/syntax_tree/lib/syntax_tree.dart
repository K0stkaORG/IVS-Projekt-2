import 'package:flutter/foundation.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';

class SyntaxTree {
  Expression? root;

  SyntaxTree([this.root]);

  /// Clears the syntax tree by setting the root to null.
  void clear() {
    root = null;
  }

  void parseEquation(String equation) {
    clear();
    root = _EquationParser(equation).parse();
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

    if (expr is SubExpression) {
      return 'Sub(-)';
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

class _EquationParser {
// TODO: PWR, ROOT
  final String input;
  int _index = 0;

  _EquationParser(this.input);

  Expression parse() {
    final expr = _parseAddition();
    _skipWhitespace();

    if (!_isAtEnd) {
      throw FormatException(
        'Unexpected token "${input[_index]}" at position $_index.',
      );
    }

    return expr;
  }

  Expression _parseAddition() {
    var left = _parseMultiplication();

    while (true) {
      _skipWhitespace();

      BinaryExpression? expr;

      if (_match('+')) {
        expr = AddExpression(leftArg: left);
      } else if (_match('-')) {
        expr = SubExpression(leftArg: left);
      } else {
        return left;
      }

      final right = _parseMultiplication();

      left.parent = expr;
      expr.rightArg = right;
      right.parent = expr;

      left = expr;
    }
  }

  Expression _parseMultiplication() {
    var left = _parsePostfix();

    while (true) {
      _skipWhitespace();

      BinaryExpression? expr;

      if (_match('*')) {
        expr = MulExpression(leftArg: left);
      } else if (_match('/')) {
        expr = DivExpression(leftArg: left);
      } else {
        return left;
      }

      final right = _parsePostfix();

      left.parent = expr;
      expr.rightArg = right;
      right.parent = expr;

      left = expr;
    }
  }

  Expression _parsePostfix() {
    var expr = _parsePrimary();

    while (true) {
      _skipWhitespace();

      if (!_match('!')) {
        return expr;
      }

      final fact = FactExpression(arg: expr);
      expr.parent = fact;
      expr = fact;
    }
  }

  Expression _parsePrimary() {
    _skipWhitespace();

    final functionCall = _tryParseFunctionCall();
    if (functionCall != null) {
      return functionCall;
    }

    if (_match('(')) {
      final expr = _parseAddition();
      _skipWhitespace();
      _expect(')');
      return expr;
    }

    if (_match('{')) {
      final expr = _parseAddition();
      _skipWhitespace();
      _expect('}');
      return expr;
    }

    return _parseLiteral();
  }

  Expression? _tryParseFunctionCall() {
    _skipWhitespace();

    final start = _index;
    final function = _tryReadFunctionName();

    if (function == null) {
      return null;
    }

    _skipWhitespace();

    if (!_match('(')) {
      _index = start;
      return null;
    }

    final arg = _parseAddition();
    _skipWhitespace();
    _expect(')');

    function.arg = arg;
    arg.parent = function;

    return function;
  }

  UnaryExpression? _tryReadFunctionName() {
    if (_matchWord('arcsin')) return ASinExpression();
    if (_matchWord('arccos')) return ACosExpression();
    if (_matchWord('arctan')) return ATanExpression();
    if (_matchWord('sin')) return SinExpression();
    if (_matchWord('cos')) return CosExpression();
    if (_matchWord('tan')) return TanExpression();
    if (_matchWord('ln')) return LnExpression();

    return null;
  }

  Expression _parseLiteral() {
    _skipWhitespace();

    final start = _index;

    while (!_isAtEnd && !_isDelimiter(input[_index])) {
      _index++;
    }

    if (start == _index) {
      throw FormatException('Expected literal at position $_index.');
    }

    return LiteralExpression(equationForm: input.substring(start, _index));
  }

  void _skipWhitespace() {
    while (!_isAtEnd && input[_index].trim().isEmpty) {
      _index++;
    }
  }

  void _expect(String char) {
    if (!_match(char)) {
      throw FormatException('Expected "$char" at position $_index.');
    }
  }

  bool _match(String char) {
    if (_isAtEnd || input[_index] != char) {
      return false;
    }

    _index++;
    return true;
  }

  bool _matchWord(String word) {
    final end = _index + word.length;

    if (end > input.length) {
      return false;
    }

    final part = input.substring(_index, end).toLowerCase();
    if (part != word) {
      return false;
    }

    _index = end;
    return true;
  }

  bool _isDelimiter(String char) {
    return char.trim().isEmpty ||
        char == '-' ||
        char == '+' ||
        char == '*' ||
        char == '/' ||
        char == '(' ||
        char == ')' ||
        char == '{' ||
        char == '}' ||
        char == '!';
  }

  bool get _isAtEnd => _index >= input.length;
}
