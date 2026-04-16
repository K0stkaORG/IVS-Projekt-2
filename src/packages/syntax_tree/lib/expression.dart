import 'package:syntax_tree/evaluation_result.dart';

class Expression {
  Expression? _parent;
  EvaluationResult? value;

  Expression({this.value});
}

class BinaryExpression extends Expression {
  Expression? leftArg;
  Expression? rightArg;

  BinaryExpression({super.value, this.leftArg, this.rightArg});
}

class UnaryExpression extends Expression {
  Expression? arg;

  UnaryExpression({super.value, this.arg});
}
