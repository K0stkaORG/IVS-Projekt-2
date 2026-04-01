import 'package:syntax_tree/expression.dart';

class LiteralExpression extends Expression {
  LiteralExpression(num value) : super(value: value);
}

class AddExpression extends BinaryExpression {
  AddExpression(super.leftArg, super.rightArg);
}

class SubExpression extends BinaryExpression {
  SubExpression(super.leftArg, super.rightArg);
}

class MulExpression extends BinaryExpression {
  MulExpression(super.leftArg, super.rightArg);
}

class DivExpression extends BinaryExpression {
  DivExpression(super.leftArg, super.rightArg);
}

class PwrExpression extends BinaryExpression {
  PwrExpression(super.leftArg, super.rightArg);
}

class SqrtExpression extends UnaryExpression {
  SqrtExpression(super.arg);
}

class FactExpression extends UnaryExpression {
  FactExpression(super.arg);
}