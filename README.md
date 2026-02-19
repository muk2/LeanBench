# LeanBench

A microbenchmarking framework for Lean 4 -- measure, compare, and report the runtime performance of your Lean code with statistical rigor.

LeanBench is the Lean equivalent of [Criterion](https://hackage.haskell.org/package/criterion) (Haskell), [Google Benchmark](https://github.com/google/benchmark) (C++), or [BenchmarkDotNet](https://benchmarkdotnet.org/) (C#). There is currently no other published runtime microbenchmarking library for Lean 4.

## Example Output

```
==============================================
  LeanBench - Lean 4 Benchmarking Framework
==============================================

------------------------------------------------------------------------------------------
  List.map vs Array.map
------------------------------------------------------------------------------------------
  benchmarking List.map (+1) 10k ...
  List.map (+1) 10k              mean   73.243 µs   ±    5.149 µs   (5050 iters)
  benchmarking Array.map (+1) 10k ...
  Array.map (+1) 10k             mean   14.325 µs   ±    0.928 µs   (5050 iters)

  Relative to first:
    List.map (+1) 10k             1.000000x  (+0.000000%)
    Array.map (+1) 10k            0.195592x  (-80.440782%)

------------------------------------------------------------------------------------------
  Sorting algorithms (n=500)
------------------------------------------------------------------------------------------
  benchmarking List.mergeSort ...
  List.mergeSort                 mean   26.873 µs   ±    1.531 µs   (5050 iters)
  benchmarking insertionSort ...
  insertionSort                  mean    3.888 µs   ±    0.410 µs   (5050 iters)

  Relative to first:
    List.mergeSort                1.000000x  (+0.000000%)
    insertionSort                 0.144710x  (-85.528983%)
```

## Quick Start

### Installation

Add LeanBench to your `lakefile.toml`:

```toml
[[require]]
name = "LeanBench"
git = "https://github.com/malchal/LeanBench"
rev = "main"
```

Or in `lakefile.lean`:

```lean
require LeanBench from git
  "https://github.com/malchal/LeanBench" @ "main"
```

Then run `lake update` to fetch the dependency.

### Minimal Example

```lean
import LeanBench

def main : IO Unit := do
  let data := Array.range 10000
  let cfg : BenchConfig := {}  -- defaults: 10 warmup, 100 min iters, 5s max

  LeanBench.runAll #[
    LeanBench.compare "sum strategies"
      "foldl"  (fun () => data.foldl (· + ·) 0)
      "forIn"  (fun () => Id.run do
        let mut s := 0; for x in data do s := s + x; s)
      cfg
  ]
```

Build and run:

```bash
lake build && .lake/build/bin/yourexe
```

## API Reference

### Core Types

#### `BenchConfig`

Controls how benchmarks are executed.

```lean
structure BenchConfig where
  warmupIterations : Nat := 10    -- JIT/cache warm-up before measurement
  minIterations    : Nat := 100   -- guaranteed minimum sample count
  maxTime          : Float := 5.0 -- wall-clock cap in seconds
```

Presets:

```lean
-- Fast/rough
{ warmupIterations := 3, minIterations := 20, maxTime := 1.0 }

-- Precise/slow
{ warmupIterations := 50, minIterations := 1000, maxTime := 10.0 }

-- Default (omit or pass {})
{}
```

#### `BenchResult`

Returned by every benchmark. Contains:

| Field        | Type    | Description                          |
|-------------|---------|--------------------------------------|
| `name`      | String  | Benchmark name                       |
| `iterations`| Nat     | Total measured iterations             |
| `meanNs`    | Float   | Arithmetic mean (nanoseconds)         |
| `stddevNs`  | Float   | Standard deviation (nanoseconds)      |
| `minNs`     | Float   | Fastest observed iteration            |
| `maxNs`     | Float   | Slowest observed iteration            |
| `medianNs`  | Float   | 50th percentile                       |
| `p5Ns`      | Float   | 5th percentile (near-best case)       |
| `p95Ns`     | Float   | 95th percentile (near-worst case)     |

#### `BenchGroup`

A named collection of `BenchResult`s, typically used for comparison.

### Combinators (User-Facing API)

These are the primary functions you'll use. All live in the `LeanBench` namespace.

#### `bench` -- Benchmark a pure function

```lean
def bench (name : String) (f : Unit -> a) (cfg : BenchConfig := {}) : IO BenchResult
```

The thunk `fun () => ...` prevents compile-time evaluation. The framework's `consume` black hole forces full evaluation of the result.

```lean
let r <- LeanBench.bench "fibonacci 25" (fun () => fib 25) cfg
```

#### `benchIO` -- Benchmark an IO action

```lean
def benchIO (name : String) (act : IO a) (cfg : BenchConfig := {}) : IO BenchResult
```

Use for IO-bound work or when you need `@[noinline]` wrappers to prevent the compiler from optimizing away pure work.

```lean
let r <- LeanBench.benchIO "read file" (IO.FS.readFile "data.txt") cfg
```

#### `group` -- Compare multiple benchmarks

```lean
def group (name : String) (benchmarks : Array (IO BenchResult)) : IO BenchGroup
```

Runs all benchmarks in order, prints each result, then prints relative performance against the first entry (the baseline).

```lean
LeanBench.group "List vs Array" #[
  LeanBench.bench "List.map"  (fun () => listData.map (· + 1)) cfg,
  LeanBench.bench "Array.map" (fun () => arrayData.map (· + 1)) cfg
]
```

#### `compare` -- Quick head-to-head

```lean
def compare (groupName : String)
    (name1 : String) (f1 : Unit -> a)
    (name2 : String) (f2 : Unit -> b)
    (cfg : BenchConfig := {}) : IO BenchGroup
```

Shorthand for a two-entry group.

```lean
LeanBench.compare "map shootout"
  "List.map"  (fun () => listData.map f)
  "Array.map" (fun () => arrayData.map f)
  cfg
```

#### `runAll` -- Run everything with a banner

```lean
def runAll (groups : Array (IO BenchGroup)) : IO Unit
```

Prints a header, runs all groups, and prints a summary.

```lean
LeanBench.runAll #[ group1, group2, group3 ]
```

### Reporting

#### `printResult` -- One-line summary

```lean
LeanBench.Report.printResult r
-- Output: "  my bench     mean   42.5 µs   ±   3.2 µs   (500 iters)"
```

#### `printDetailed` -- Full statistical breakdown

```lean
LeanBench.Report.printDetailed r
-- Output:
--   Benchmark: my bench
--     Iterations : 500
--     Mean       : 42.500 µs
--     Std Dev    : 3.200 µs
--     Min        : 38.100 µs
--     Max        : 55.200 µs
--     Median     : 41.800 µs
--     P5         : 39.000 µs
--     P95        : 48.700 µs
```

#### `formatNs` -- Human-readable time

Automatically selects the appropriate unit (ns, us, ms, s) based on magnitude.

## Architecture

LeanBench is ~500 lines across 7 modules organized as a pipeline:

```
Timer --> Runner --> Stats --> Report
                       ^
                 Combinators (user API)
                       ^
                    Basic (types)
```

### Module Details

| Module | File | Lines | Purpose |
|--------|------|-------|---------|
| **Basic** | `LeanBench/Basic.lean` | 43 | Core data types: `BenchConfig`, `BenchResult`, `BenchGroup`. These are pure structures with no logic. |
| **Timer** | `LeanBench/Timer.lean` | 45 | High-resolution timing via `IO.monoNanosNow`. Includes `consume`, a black-hole function that writes to an `IO.Ref` to force the runtime to fully evaluate a value, preventing dead-code elimination. Provides `timePure` (for thunks) and `timeIO` (for IO actions). |
| **Stats** | `LeanBench/Stats.lean` | 59 | Statistical analysis: `mean`, `variance`, `stddev`, `min`, `max`, `sortAsc`, `percentileSorted` (with linear interpolation), `median`, and general `percentile`. All operate on `Array Float`. |
| **Runner** | `LeanBench/Runner.lean` | 92 | Benchmark execution engine. Runs warm-up iterations to prime caches and JIT, then collects timing samples in two phases: (1) unconditionally runs `minIterations`, (2) continues until `maxTime` seconds elapse. Builds a `BenchResult` from raw samples. |
| **Report** | `LeanBench/Report.lean` | 75 | Pretty-printing. `formatNs` auto-selects units. `printResult` gives a compact one-liner. `printDetailed` shows full statistics. `printGroup` adds relative comparisons. |
| **Combinators** | `LeanBench/Combinators.lean` | 65 | User-facing API that ties everything together: `bench`, `benchIO`, `group`, `compare`, `runAll`. These are the functions you import and call. |
| **Examples** | `LeanBench/Examples.lean` | 103 | Bundled example benchmarks (List vs Array map, sorting, string concat, foldl). Not imported by the library root -- only used by the example executable. |

### Key Design Decisions

**`consume` (dead-code elimination prevention):** Lean's compiler aggressively optimizes away unused computations. The `consume` function (`Timer.lean`) writes the benchmark result to an `IO.Ref`, forcing the runtime to fully evaluate it. This is equivalent to `std::hint::black_box` in Rust or `criterion::black_box` in Haskell.

**Two-phase collection:** The runner always executes at least `minIterations` samples (for statistical significance), then continues collecting until the wall-clock budget (`maxTime`) is exhausted. This balances precision against total runtime.

**`@[noinline]` for pure benchmarks:** When benchmarking pure functions via `benchIO`, wrap your computation in an `@[noinline]` function to prevent the Lean compiler from evaluating it at compile time:

```lean
@[noinline] def runMyAlgo (input : Array Nat) : IO (Array Nat) := do
  return myAlgo input

-- Then benchmark it:
benchIO "my algo" (runMyAlgo data) cfg
```

The `bench` combinator with `fun () => ...` handles this for many cases, but `@[noinline]` is the reliable escape hatch for aggressive optimizations.

**Monotonic clock:** Uses `IO.monoNanosNow` (not wall-clock time) for measurements, which is immune to system clock adjustments.

## Testing

LeanBench includes two test suites:

```bash
# Build and run stats unit tests (mean, stddev, percentiles, edge cases)
lake build test-stats && .lake/build/bin/test-stats

# Build and run timer/runner sanity tests (timing proportionality, invariants)
lake build test-timer && .lake/build/bin/test-timer

# Run the bundled example benchmarks
lake build leanbench && .lake/build/bin/leanbench
```

## Real-World Usage

LeanBench has been dogfooded on two other Lean 4 libraries:

**DiffEquations** -- comparing ODE solver performance:
```
  Scalar solvers: exponential growth (1000 steps)
  Euler           mean   30.3 µs    -- 1.0x (baseline)
  Heun            mean   49.7 µs    -- 1.6x (2 function evals per step)
  RK4             mean   83.7 µs    -- 2.8x (4 function evals per step)
```

**VerifiedRegex** -- comparing matching engines:
```
  Kleene star: a* on 200-char input
  derivative      mean    3.96 µs   -- 1.0x (baseline)
  NFA             mean   41.61 µs   -- 10.5x slower
```

## Lean Toolchain

This library targets **Lean 4.28.0** (`leanprover/lean4:v4.28.0`).

## License

MIT -- see [LICENSE](LICENSE).
