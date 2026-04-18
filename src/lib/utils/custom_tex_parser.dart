import 'package:math_expressions/math_expressions.dart';
import 'package:math_keyboard/math_keyboard.dart';

class CustomTeXParser extends TeXParser {
  CustomTeXParser(super.inputString);

  @override
  void addFactorial(List<Expression> result) {
    final operand = result.removeLast();
    result.add(Variable('${operand.toString()}!'));
  }
}
