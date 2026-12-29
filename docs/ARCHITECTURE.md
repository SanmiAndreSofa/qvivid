# qvivid architecture

## Layered model

```mermaid
flowchart TD
    A["R circuit API"] --> B["Validated circuit IR"]
    B --> C["Backend selection"]
    C --> D["Registered C statevector routines"]
    C --> E["Reference R backend"]
    D --> H["Stable result schema"]
    E --> H
    H --> I["Tidy state and trajectory data"]
    I --> J["Static plots"]
    I --> K["GIF animation"]
```

## Circuit contract

A `qv_circuit` stores operations as data. Gate constructors return a modified
circuit and never mutate the global environment. qvivid 0.2.x supports:

- one-based R qubit and classical-bit indices;
- one- and two-qubit unitaries;
- mapped composition, adjoints and controlled gates, with the Toffoli gate
  decomposed into five two-qubit gates so each step can be inspected;
- terminal measurement;
- per-operation labels and parameters;
- a schema version for format identification and compatibility checks.

Qubit 1 is the least significant statevector bit. A two-qubit unitary supplied
for `c(q1, q2)` uses the local matrix basis `|00⟩, |01⟩, |10⟩, |11⟩` with `q1`
as the first, locally most-significant qubit. The simulation tests cover this
convention in both qubit orders.

## Backend contract

The public entry point is `simulate_quantum()`. Backends receive a validated
circuit and initial state and return the same `qv_result` fields. qvivid 0.2.x
has two implementations:

- `native`: C kernels registered through R's `.Call` API, with no external
  compiled dependency;
- `reference`: readable vectorized R code used for numerical parity checks.

`backend = "auto"` selects native code in an installed package and falls back
to the reference engine in source-only development sessions.

For an unrecorded circuit, a single native call duplicates the input once
and updates this private buffer in place. A recorded run keeps a separate
state after each unitary. Both paths use the same pair and quartet kernels.
Specializations test the matrix entries exactly, never the display label.
Both use `O(2^n)` time for a gate and `O(2^n)` state memory, without a
full operator matrix. Native routines are declared in `src/init.c`, registered
with `R_registerRoutines()`, and loaded with dynamic symbol lookup disabled.

## Result contract

A `qv_result` contains:

- the originating circuit;
- the final complex statevector;
- a compact exact-probability vector, with tidy labels materialized lazily;
- optional shot counts;
- seed, backend, and elapsed time;
- an optional gate-by-gate trajectory;
- a result schema version.

The documented field names and meanings form the 0.2.x result contract for
both current backends.

## Analysis and sampling

Pauli words compile to bit masks for amplitude permutations and signs.
The C implementation sums the real terms with compensation. The portable R
implementation processes bounded blocks. Neither constructs a full operator.
Reduced states contract a reshaped pure vector over the discarded axes.
Entropy uses the smaller side of the bipartition to limit memory.

The sampling path draws basis indices before routing them to classical bits
and formatting only distinct outcomes. Exact readout instead marginalizes
in destination order. Unused classical bits always read zero. Neither path
allocates a table indexed by every possible classical register value.

## Visualization contract

`state_data()`, `trajectory_data()`, `bloch_vector()`,
`trajectory_bloch()`, `measurement_data()` and `trajectory_pauli()` provide
tabular data for visual code.
Plots and animations do not reach into native memory or re-run a circuit. This
keeps visual behavior deterministic and separates rendering from execution.

The base graphics engine is dependency-free. Optional `ggplot2` output is for
publication composition, while `gifski` encodes trajectory frames.

## Current package boundaries

The public circuit constructors validate and return `qv_circuit` data. The two
simulation backends consume that representation and return the same
`qv_result` schema. Data helpers then convert results into the tabular forms
used by plots and animations.

Custom one- and two-qubit matrices enter through the validated gate API. qvivid
0.2.x does not expose public backend registration, transpilation, noise-model,
serialization, or remote-provider interfaces. Those capabilities are outside
the current architecture contract.
