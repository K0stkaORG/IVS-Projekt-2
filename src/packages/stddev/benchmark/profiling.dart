import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';
import 'package:benchmark_harness/benchmark_harness.dart';
import 'package:math_core/math_core.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/expression_types.dart';
import 'package:syntax_tree/syntax_tree.dart';
import 'package:vm_service/vm_service.dart';
import 'package:vm_service/vm_service_io.dart';

import '../bin/stddev.dart';

// ---------------------------------------------------------------------------
// Benchmark
// ---------------------------------------------------------------------------

/// Benchmarks the full stddev pipeline for [count] numbers:
/// input parsing (tokenising a whitespace-delimited string into
/// [LiteralExpression]s), expression-tree construction, and evaluation.
///
/// Random number generation is excluded from the measurement — it happens
/// once in [setup], not on every [run] iteration.
class StddevBenchmark extends BenchmarkBase {
  final int count;

  /// Pre-generated space-separated number string used as benchmark input.
  /// Produced once in [setup] so that random-number generation is not
  /// included in the measured time.
  late String inputString;

  StddevBenchmark(this.count)
    : super('StdDev_${count.toString().padLeft(6, "_")}');

  @override
  void setup() {
    final random = Random();
    inputString = List.generate(
      count,
      (_) => ((random.nextDouble() - 0.5) * 20000).toStringAsFixed(6),
    ).join(' ');
  }

  @override
  void run() {
    // Tokenise the whitespace-delimited input string and wrap each token in a
    // LiteralExpression, matching the parsing logic in bin/stddev.dart.
    final numbers = inputString
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .map<Expression>((s) => LiteralExpression(equationForm: s))
        .toList();

    final expr = buildStddevExpression(numbers);
    final tree = SyntaxTree(expr);
    MathCore.evaluate(tree, 10);
  }
}

// ---------------------------------------------------------------------------
// Programmatic CPU profiler
// ---------------------------------------------------------------------------

/// Connects to the Dart VM service running inside *this* process and
/// drives CPU profiling automatically: clears the sample buffer before the
/// benchmarks run, then collects and saves the samples afterwards.
///
/// Requires the process to be launched with [--observe]:
///   dart run --observe benchmark/profiling.dart
class CpuProfiler {
  final VmService _service;
  final String _isolateId;

  CpuProfiler._(this._service, this._isolateId);

  /// Connects to the VM service of the currently running process.
  /// Throws a [StateError] if the VM service is not enabled.
  static Future<CpuProfiler> connect() async {
    final info = await developer.Service.getInfo();
    final wsUri = info.serverWebSocketUri;

    if (wsUri == null) {
      throw StateError(
        'VM service is not enabled.\n'
        'Run with: dart run --observe benchmark/profiling.dart',
      );
    }

    final service = await vmServiceConnectUri(wsUri.toString());
    final vm = await service.getVM();
    final isolateId = vm.isolates!.first.id!;
    return CpuProfiler._(service, isolateId);
  }

  /// Verifies the CPU profiler is active, sets the sampling period to its
  /// minimum (50 μs), and clears the ring-buffer so the recording starts clean.
  ///
  /// Throws a [StateError] before any benchmark runs if the profiler is off.
  /// The most common cause is launching with [--enable-vm-service] instead of
  /// [--observe]: the former only opens the VM service channel; the latter
  /// also enables the CPU sampler.
  Future<void> start() async {
    // Probe the profiler before the benchmarks run. getCpuSamples throws
    // RPCError(100) when the sampler is off, giving a clear error early.
    try {
      await _service.getCpuSamples(_isolateId, 0, 1);
    } on RPCError catch (e) {
      if (e.code == 100) {
        throw StateError(
          'CPU profiler is disabled.\n'
          '--enable-vm-service only opens the VM service channel; it does not\n'
          'start the CPU sampler. Use --observe instead:\n'
          '  dart run --observe benchmark/profiling.dart',
        );
      }
      rethrow;
    }

    // Push sampling to the VM minimum (50μs). On Linux/macOS this approaches
    // 20kHz; on Windows the OS timer resolution caps the effective rate at
    // ~64Hz regardless of this value — that is a Windows kernel limitation,
    // not Dart's.
    await _service.setFlag('profile_period', '50');

    // Profiler confirmed active — clear the buffer so only benchmark samples
    // are captured from this point forward.
    await _service.clearCpuSamples(_isolateId);
    print('[profiler] CPU sample buffer cleared — recording started.\n');
  }

  /// Fetches all CPU samples collected since [start], writes them to
  /// [outputPath] as JSON, and disconnects from the VM service.
  ///
  /// The saved file can be imported into Dart DevTools offline:
  ///   CPU Profiler tab → "Load from file" button (top-right).
  Future<void> stop(String outputPath) async {
    // 2^53 microseconds ≈ 285 years — safely covers all samples regardless
    // of when the VM started without risking integer overflow in the protocol.
    const allTime = 9007199254740992; // 2^53
    final samples = await _service.getCpuSamples(_isolateId, 0, allTime);

    final outFile = File(outputPath);
    await outFile.writeAsString(jsonEncode(samples.toJson()));

    print('\n[profiler] Profile saved → ${outFile.path}');
    print(
      '[profiler] To view: open Dart DevTools → CPU Profiler → "Load from file".',
    );

    await _service.dispose();
  }
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

void main() async {
  final profiler = await CpuProfiler.connect();

  print(
    'Running in-process benchmarks using randomly generated doubles'
    ' from the range <-10000; 10000>...\n',
  );

  await profiler.start();

  StddevBenchmark(10).report();
  StddevBenchmark(100).report();
  StddevBenchmark(1000).report();
  StddevBenchmark(10000).report();
  StddevBenchmark(100000).report();

  await profiler.stop('benchmark/profile.json');
}
