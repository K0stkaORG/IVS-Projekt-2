import 'package:syntax_tree/expression.dart';

class LiteralExpression extends Expression {
  /// The string representation of the literal, e.g. "1", "0.5", "pi", "e", etc.
  /// Decimal separator is a dot, thousands separator isn't used.
  /// Whole numbers must be represented with a decimal point, e.g. "1" must be represented as "1.0".
  /// Numbers between 0 and 1 must have a leading zero, e.g. "0.5" instead of ".5".
  /// Literal expressions can't be negative
  late String equationForm;

  LiteralExpression({required this.equationForm, super.value});
}

class AddExpression extends BinaryExpression {
  AddExpression({super.value, super.leftArg, super.rightArg});
}

class SubExpression extends BinaryExpression {
  SubExpression({super.value, super.leftArg, super.rightArg});
}

class MulExpression extends BinaryExpression {
  MulExpression({super.value, super.leftArg, super.rightArg});
}

class DivExpression extends BinaryExpression {
  DivExpression({super.value, super.leftArg, super.rightArg});
}

class PwrExpression extends BinaryExpression {
  PwrExpression({super.value, super.leftArg, super.rightArg});
}

class RootExpression extends BinaryExpression {
  RootExpression({super.value, super.leftArg, super.rightArg});
}

class LogExpression extends BinaryExpression {
  LogExpression({super.value, super.leftArg, super.rightArg});
}

class SinExpression extends UnaryExpression {
  SinExpression({super.value, super.arg});
}

class CosExpression extends UnaryExpression {
  CosExpression({super.value, super.arg});
}

class ASinExpression extends UnaryExpression {
  ASinExpression({super.value, super.arg});
}

class ACosExpression extends UnaryExpression {
  ACosExpression({super.value, super.arg});
}

class ATanExpression extends UnaryExpression {
  ATanExpression({super.value, super.arg});
}

class TanExpression extends UnaryExpression {
  TanExpression({super.value, super.arg});
}

class LnExpression extends UnaryExpression {
  LnExpression({super.value, super.arg});
}

class AbsExpression extends UnaryExpression {
  AbsExpression({super.value, super.arg});
}

class FactExpression extends UnaryExpression {
  FactExpression({super.value, super.arg});
}
