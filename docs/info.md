## How it works

This project is a small digital "toy" simulation of qubit-like behaviour, built entirely from
ordinary digital logic (registers, comparators and LFSRs) — it does not perform real quantum
computation, it only imitates the classic textbook example of a qubit and entanglement using
probabilistic digital logic.

Three independent blocks run in parallel:

- **Qubit 1** and **Qubit 2**: each has an 8-bit "collapse threshold" register (`P(0) = thresh/256`).
  On reset it starts in a definite state (0 or 1) as set by `ui_in[0]` / `ui_in[1]`, giving a
  threshold of 255 or 0 respectively (i.e. deterministic collapse). Asserting `apply_h` loads the
  threshold with 128, mimicking a Hadamard gate that puts the qubit into a 50/50 superposition.
  Asserting `measure` "collapses" the qubit: the threshold is compared against a free-running LFSR
  (linear feedback shift register) acting as a pseudo-random number source, and the result (0 or 1)
  is latched.
- **Entangled pair**: a third block does the same trick for a two-qubit entangled state (`c00_thresh`),
  so both entangled outputs collapse to the same correlated value (`00` or `11`) when measured.

Three independent 8-bit maximal-length LFSRs (taps 8,6,5,4; period 255; seeded with fixed values)
provide the pseudo-random numbers used for the probabilistic collapse — this is a simplified
stand-in for real quantum randomness.

> **Important limitation — this is *not* true randomness.** The LFSRs are a fully deterministic
> linear recurrence: given the fixed seeds and taps (both public, in `project.v`), every future
> "measurement" outcome is, in principle, entirely predictable — this reproduces the *statistics*
> of a quantum measurement (50/50 split, deterministic definite states), not the underlying physical
> indeterminism. The sequence also repeats after only 255 clock cycles. For an educational digital
> demo within a single Tiny Tapeout tile this is the standard, appropriate technique (there is no
> analog entropy source available), but it should not be described as a genuine random-number
> generator.
>
> Verified in simulation: measuring Q1 and Q2 independently after Hadamard over 250 trials gave a
> joint distribution of P(00)=24.0%, P(01)=25.2%, P(10)=25.2%, P(11)=25.6% — consistent with the two
> qubits' collapses being statistically independent, despite all three LFSRs sharing the same tap
> polynomial (only the seeds differ).

> **Note:** an earlier revision compared a squared *amplitude* (max value 49) against the full
> 0–255 LFSR range, which skewed the "50/50" superposition to ~10/90 and made "definite" states
> only ~80% reliable. This was fixed by using a direct 8-bit probability threshold instead, verified
> in simulation to give a 50.0% split (125/250 trials) after Hadamard and a fully deterministic
> result for definite states.

## How to test

Drive the inputs as digital switches:

- `ui_in[0]` (`in_q1`): initial state of qubit 1 before reset.
- `ui_in[1]` (`in_q2`): initial state of qubit 2 before reset.
- `ui_in[2]` (`apply_h`): pulse high for one clock cycle to put the qubit(s) into superposition.
- `ui_in[3]` (`measure`): pulse high for one clock cycle to collapse/measure the qubit(s).

Sequence to try:
1. Set `in_q1`/`in_q2` to the desired initial values and pulse reset (`rst_n` low then high).
2. Read `uo_out[0]`/`uo_out[1]` (qubit 1 / qubit 2 results) and `uo_out[2]`/`uo_out[3]` (entangled
   pair results) — right after reset they simply mirror the initial inputs.
3. Pulse `apply_h` to load the superposition amplitude.
4. Pulse `measure` and observe that the outputs now collapse pseudo-randomly (driven by the
   internal LFSRs) according to the loaded amplitude.

## External hardware

None. The design was prototyped in Wokwi using a DIP switch (inputs), a push-button (reset), a
clock generator, and four LEDs (outputs) — see the original Wokwi project.
