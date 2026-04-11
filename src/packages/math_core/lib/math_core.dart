import 'package:math_core/rational_approximation.dart';
import 'package:math_core/real_math.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';
import 'package:syntax_tree/syntax_tree.dart';
import 'package:syntax_tree/evaluation_result.dart';
import 'package:math_core/rational_math.dart';

/// MathCore is a math library that evaluates the value of each node in a given syntax tree.
/// It uses constructive real arithmetic to guarantee maximum error of 1 in the last evaluated decimal place.

/// This implementation is heavily inspired by the modified version of the calculator developed by
/// Hans-J. Boehm at SGI ([https://www.hboehm.info/new_crcalc/CRCalc.html])
class MathCore {
  MathCore._();

  /// Evaluates the value of the given syntax [tree] to the specified [precision] and also the intermediate results
  /// of each node to the precision required for the calculation.
  /// Nothing is returned, instead the results/errors are stored in the nodes themselves.
  static void evaluate(SyntaxTree tree, int precision) {
    /// If the tree is empty, there's nothing to evaluate
    if (tree.root == null) return;

    /// Start the recursive evaluation from the root node
    _evaluateExpression(tree.root!, precision);
  }

  /// Recursively evaluates the value of the given [expression] to the specified [precision].
  static void _evaluateExpression(Expression expression, int precision) {
    // Based on the type of the expression, branch out to the appropriate evaluation logic
    switch (expression) {
      // 1, 2, -0.5, etc.
      case LiteralExpression literal:
        // TODO: Implement irrational literals (e.g. pi, e)

        if (literal.value == null) {
          literal.value = ErrorResult('Invalid literal');
          return;
        }

        return;

      // sqrt, fact, etc.
      case UnaryExpression unary:
        final child = unary.arg;

        // Check that the argument exists
        if (child == null) {
          unary.value = ErrorResult("Missing argument");
          return;
        }

        // TODO: Calculate what precision is required for the child expression based on the operator and the desired precision of the result
        final requiredChildPrecision = precision;

        // Evaluate the argument subtree
        _evaluateExpression(child, requiredChildPrecision);

        // Based on the result of the child expression evaluation, pick the appropriate logic for the result of this expression
        switch (child.value) {
          // For now, all unary operators only work on the constructive real numbers, so if the child expression is
          // rational, we need to calculate the real approximation
          case RationalResult rationalResult:
            approximateRationalToPrecision(
              rationalResult,
              requiredChildPrecision,
            );

          // Handle the real result
          case RealResult():
            RealMath.EvaluateUnaryExpression(unary, precision);

          // If the result wasn't rational nor real, an error must have occurred somewhere in the subtree evaluation. This node is thus indeterminite.
          default:
            expression.value = IndeterminateResult();
        }

      // +, ×, etc.
      case BinaryExpression binary:
        final left = binary.leftArg, right = binary.rightArg;

        // Check that both arguments exist
        if (left == null || right == null) {
          binary.value = ErrorResult("Missing argument");
          return;
        }

        // TODO: Calculate what precision is required for the child expression based on the operator and the desired precision of the result
        final requiredChildPrecision = precision;

        // Evaluate both argument subtrees
        _evaluateExpression(left, requiredChildPrecision);
        _evaluateExpression(right, requiredChildPrecision);

        // If evaluation of any of the subtrees errored, this node is indeterminate
        if (left.value is ErrorResult ||
            left.value is IndeterminateResult ||
            right.value is ErrorResult ||
            right.value is IndeterminateResult) {
          expression.value = IndeterminateResult();
          return;
        }

        // If both subtrees are rational, stay in rational realm
        if (left.value is RationalResult && right.value is RationalResult)
          RationalMath.EvaluateBinaryExpression(binary);
        // otherwise fallback to constructive real arithmetic
        else {
          // Ensure both arguments have a constructive real approximation
          if (left.value is RationalResult)
            approximateRationalToPrecision(
              left.value as RationalResult,
              requiredChildPrecision,
            );
          else if (right.value is RationalResult)
            approximateRationalToPrecision(
              right.value as RationalResult,
              requiredChildPrecision,
            );

          RealMath.EvaluateBinaryExpression(binary, precision);
        }

        return;

      default:
        expression.value = ErrorResult(
          "Invalid expression type: ${expression.runtimeType}",
        );
    }
  }
}
