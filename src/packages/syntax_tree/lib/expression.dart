class Expression {
  Expression? parent;
  String? error;
  num? value;
  int? precision;

  Expression({
    this.parent,
    this.error = "",
    this.value = 0,
    this.precision = 0,
  });
}

class BinaryExpression extends Expression {
  Expression leftArg;
  Expression rightArg;

  BinaryExpression(this.leftArg, this.rightArg);
}

class UnaryExpression extends Expression {
  Expression arg;

  UnaryExpression(this.arg);
}

class LiteralExpression extends Expression {
  LiteralExpression(super.value);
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