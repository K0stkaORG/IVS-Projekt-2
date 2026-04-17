import 'package:syntax_tree/utils.dart';
import 'expression.dart';
import 'expression_types.dart';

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

  void printTree() {
    printSyntaxTree(this);
  }
}

class _EquationParser {
  // TODO: PWR, ROOT, log, opravit ! a ABS,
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
