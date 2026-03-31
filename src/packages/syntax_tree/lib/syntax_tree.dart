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

class SyntaxTree {
  Expression? root;

  void clear() {
    // deletes the tree
  }

  void addExpression(Object input) {
    // add expression to tree
  }

  void replaceExpression(Expression target, Expression replacement) {
    // replace expresion with different one
  }

  void applyExpression(
    Expression target,
    Object op, {
    required bool shouldBindNext,
    Expression? nextExpression,
  }) {
    // applies operation onto Expression, optionaly bind next Expression and the other argument
  }

  void removeExpression(Expression exp) {
    // remove expression from tree
  }

  List<Expression>? getErrorExpresions() {
    // returns list of expressions with error
    return null;
  }

  List<Expression>? getLeafExpressions() {
    // returns list of leaf expressions
    return null;
  }
}
