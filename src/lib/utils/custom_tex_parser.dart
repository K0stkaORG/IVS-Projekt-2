import 'package:math_expressions/math_expressions.dart';
import 'package:math_keyboard/math_keyboard.dart';

class CustomTeXParser extends TeXParser {
  CustomTeXParser(String inputString)
    : super(inputString.replaceAll(r'\pi', r'{\pi}').replaceAll('e', r'{e}'));

  @override
  void addFactorial(List<Expression> result) {
    final operand = result.removeLast();
    result.add(Variable('${operand.toString()}!'));
  }
}
