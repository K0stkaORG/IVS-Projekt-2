class Expression {
  Expression? parent;
  String? error;
  num? value;
  int? precision;

  Expression({
    this.parent = null,
    this.error = "",
    this.value = 0,
    this.precision = 0,
  });
}

class BinaryExpression extends Expression {
  Expression leftArg;
  Expression rightArg;

  BinaryExpression(this.leftArg = null, this.rightArg = null);
}

class UnaryExpression extends Expression {
  Expression arg;

  UnaryExpression(this.arg = null);
}