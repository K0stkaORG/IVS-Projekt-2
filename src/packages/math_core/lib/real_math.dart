import 'package:syntax_tree/evaluation_result.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';

class RealMath {
  RealMath._();

  static void EvaluateUnaryExpression(
    UnaryExpression expression,
    int precision,
  ) {
    switch (expression) {
      case SqrtExpression sqrt:
        return _evaluateSqrtExpression(sqrt, precision);

      case FactExpression fact:
        return _evaluateFactExpression(fact, precision);

      default:
        expression.value = ErrorResult(
          "Unsupported unary operation: ${expression.runtimeType}",
        );
    }
  }

  static void EvaluateBinaryExpression(
    BinaryExpression expression,
    int precision,
  ) {
    expression.value = ErrorResult(
      "Unsupported binary operation: ${expression.runtimeType}",
    );
  }

  static void _evaluateSqrtExpression(
    SqrtExpression expression,
    int precision,
  ) {
    expression.value = ErrorResult("Square root is not implemented");
  }

  static void _evaluateFactExpression(
    FactExpression expression,
    int precision,
  ) {
    expression.value = ErrorResult("Factorial is not implemented");
  }
}
