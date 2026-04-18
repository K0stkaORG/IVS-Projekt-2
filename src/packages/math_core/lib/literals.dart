import 'package:syntax_tree/evaluation_result.dart';
import 'package:syntax_tree/expression_types.dart';

/// Helper class for calculating the values of literals
class Literals {
  Literals._();

  /// Checks, whether the given [literal] is an irrational literal (e.g. pi, e).
  static bool isIrrationalLiteral(LiteralExpression literal) {
    return literal.equationForm == 'pi' || literal.equationForm == 'e';
  }

  /// Evaluates the value of a rational [literal] (e.g. 1, -0.5, etc.).
  static void evaluateRationalLiteral(LiteralExpression literal) {
    // Split the string representation of the literal into its components (e.g. "1.5" -> ["1", "5"])
    final components = literal.equationForm.split('.');

    // All literals must have exactly 2 components (e.g. "1.0" is valid, but "1" and "1.5.3" are not)
    if (components.length != 2) {
      literal.value = ErrorResult('Invalid literal: ${literal.equationForm}');
      return;
    }

    // Check that the whole part and the fractional part contain only digits
    if (!RegExp(r'^\d+$').hasMatch(components[0]) ||
        !RegExp(r'^\d+$').hasMatch(components[1])) {
      literal.value = ErrorResult('Invalid literal: ${literal.equationForm}');
      return;
    }

    // Convert the components into a rational number (e.g. "1.5" -> 15/10)
    final numerator = BigInt.parse("${components[0]}${components[1]}");
    final denominator = BigInt.from(10).pow(components[1].length);

    // Store the result in the literal's value
    literal.value = RationalResult(
      numerator: numerator,
      denominator: denominator,
    );
  }

  /// Evaluates the value of an irrational [literal] (e.g. pi, e) to the specified [precision].
  static void evaluateIrrationalLiteral(
    LiteralExpression literal,
    int precision,
  ) {}
}
