import 'package:syntax_tree/evaluation_result.dart';
import 'package:syntax_tree/expression.dart';

class RationalMath {
  RationalMath._();

  static void EvaluateBinaryExpression(BinaryExpression expression) {
    expression.value = ErrorResult(
      "Unsupported binary operation: ${expression.runtimeType}",
    );
  }
}
