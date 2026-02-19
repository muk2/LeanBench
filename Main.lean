/-
  Main executable for LeanBench - runs example benchmarks.
-/
import LeanBench
import LeanBench.Examples

def main : IO Unit :=
  LeanBench.Examples.runExamples
