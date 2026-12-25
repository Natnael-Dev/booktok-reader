# Unit Test Suite Guidelines

## No Wall-Clock Benchmarks in Unit Tests

Timing assertions and wall-clock benchmarks (e.g. using `Stopwatch`, `DateTime.now()` diffs, or assertions on `elapsedMilliseconds`) are strictly forbidden in `flutter test`.

### Rationale
- Wall-clock assertions are non-deterministic and prone to intermittent failures under variable CPU load and CI environments.
- Performance validation and profiling belong in dedicated device profiling tasks with raw logs, never in the unit test suite.

### Rules
1. Never assert on elapsed real time, execution speed, or stopwatch measurements in unit/widget tests.
2. Any search for `Stopwatch` or `elapsedMilliseconds` across `test/` must return zero hits (enforced by `test/benchmark_guard_test.dart`).
