/-
  LeanBench.Timer - High-resolution timing utilities
-/
import LeanBench.Basic

namespace LeanBench.Timer

/-- Read the monotonic clock in nanoseconds. -/
def getNanos : IO Nat :=
  IO.monoNanosNow

/-- A "black hole" that prevents the compiler from optimising away
    the computation of a value.  We store the value into an `IO.Ref`
    that is never read, which forces full evaluation. -/
@[noinline]
def consume (x : α) : IO Unit := do
  -- Writing to a ref forces the runtime to fully evaluate `x`.
  let r ← IO.mkRef x
  let _ ← r.get
  pure ()

/-- Time a pure function (Unit -> a), returning elapsed nanoseconds.
    The result of `f ()` is forced via `consume` so the compiler
    cannot eliminate the work. -/
def timePure (f : Unit → α) : IO Nat := do
  let start ← getNanos
  let v := f ()
  consume v
  let stop ← getNanos
  return stop - start

/-- Time an IO action, returning (result, elapsed nanoseconds). -/
def timeIO (act : IO α) : IO (α × Nat) := do
  let start ← getNanos
  let r ← act
  consume r
  let stop ← getNanos
  return (r, stop - start)

/-- Time an IO action, discarding its result and returning only elapsed nanoseconds. -/
def timeIO_ (act : IO α) : IO Nat := do
  let (_, ns) ← timeIO act
  return ns

end LeanBench.Timer
