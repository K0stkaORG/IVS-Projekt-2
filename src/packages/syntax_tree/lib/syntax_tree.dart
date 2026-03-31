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
