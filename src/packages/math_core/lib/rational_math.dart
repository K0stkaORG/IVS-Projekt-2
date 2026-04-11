import 'package:syntax_tree/evaluation_result.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';

/// Helper class for evaluating rational expressions.
class RationalMath {
  RationalMath._();

  /// Evaluates a binary expression where both arguments are rational numbers. Supported operations are
  /// addition, subtraction, multiplication and division. Trusts the caller to ensure, that the arguments are
  /// actually rational numbers, otherwise the behavior is undefined.
  static void EvaluateBinaryExpression(BinaryExpression expression) {
    switch (expression) {
      case AddExpression add:
        return _evaluateAddExpression(add);

      case SubExpression sub:
        return _evaluateSubExpression(sub);

      case MulExpression mul:
        return _evaluateMulExpression(mul);

      case DivExpression div:
        return _evaluateDivExpression(div);

      default:
        expression.value = ErrorResult(
          "Unsupported binary operation: ${expression.runtimeType}",
        );
    }
  }

  /// Evaluates addition of two rational numbers.
  /// Uses the formula: a/b + c/d = (ad + bc) / bd
  static void _evaluateAddExpression(AddExpression expression) {
    RationalResult left = expression.leftArg!.value as RationalResult,
        right = expression.rightArg!.value as RationalResult;

    final commonDenominator = left.denominator * right.denominator;
    final leftNumerator = left.numerator * right.denominator;
    final rightNumerator = right.numerator * left.denominator;
    final resultNumerator = leftNumerator + rightNumerator;

    expression.value = RationalResult(
      numerator: resultNumerator,
      denominator: commonDenominator,
    );
  }

  /// Evaluates subtraction of two rational numbers.
  /// Uses the formula: a/b - c/d = (ad - bc) / bd
  static void _evaluateSubExpression(SubExpression expression) {
    RationalResult left = expression.leftArg!.value as RationalResult,
        right = expression.rightArg!.value as RationalResult;

    final commonDenominator = left.denominator * right.denominator;
    final leftNumerator = left.numerator * right.denominator;
    final rightNumerator = right.numerator * left.denominator;
    final resultNumerator = leftNumerator - rightNumerator;

    expression.value = RationalResult(
      numerator: resultNumerator,
      denominator: commonDenominator,
    );
  }

  /// Evaluates multiplication of two rational numbers.
  /// Uses the formula: a/b * c/d = (ac) / (bd)
  static void _evaluateMulExpression(MulExpression expression) {
    RationalResult left = expression.leftArg!.value as RationalResult,
        right = expression.rightArg!.value as RationalResult;

    final resultNumerator = left.numerator * right.numerator;
    final resultDenominator = left.denominator * right.denominator;

    expression.value = RationalResult(
      numerator: resultNumerator,
      denominator: resultDenominator,
    );
  }

  /// Evaluates division of two rational numbers.
  /// Uses the formula: (a/b) / (c/d) = (ad) / (bc)
  static void _evaluateDivExpression(DivExpression expression) {
    RationalResult left = expression.leftArg!.value as RationalResult,
        right = expression.rightArg!.value as RationalResult;

    final resultNumerator = left.numerator * right.denominator;
    final resultDenominator = left.denominator * right.numerator;

    expression.value = RationalResult(
      numerator: resultNumerator,
      denominator: resultDenominator,
    );
  }
}
