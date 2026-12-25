# Branch Predictor in SystemVerilog

Two branch predictors, **bimodal** and **gshare**, written in SystemVerilog and checked with self-checking testbenches. A third testbench compares how often each one guesses wrong.

## Background

A pipelined processor fetches the next instruction before it knows whether a branch will be taken. A branch predictor makes a guess so that the pipeline can keep going. A wrong guess costs time, because the instructions fetched after it must be thrown away.

## Design

### 2-bit saturating counter (`sat_counter.sv`)

| Count | Meaning | Prediction |
|---|---|---|
| 0 | strongly not taken | not taken |
| 1 | weakly not taken | not taken |
| 2 | weakly taken (reset value) | taken |
| 3 | strongly taken | taken |

The counter moves up when a branch is taken and down when it is not, and it stops at 0 and 3. A single unusual result does not change a strong prediction.

### Bimodal (`bimodal.sv`)

A table of 16 counters. Four bits of the branch address choose the counter:

    index = pc[5:2]

Prediction and update have separate address inputs, because a processor predicts one branch while an older one is finishing.

**Weakness:** it only knows which branch it is looking at, not what happened recently. Branches with the same index bits also share a counter (aliasing), for example `0x104` and `0x144`.

### Gshare (`gshare.sv`)

Gshare adds a 4-bit history register that holds the results of the last four branches, and XORs it with the address bits:

    index = pc[5:2] ^ history

The same branch can now use a different counter after each recent history, so gshare can learn repeating patterns.

The history can change between a branch's prediction and its update, because other branches finish in between. So gshare outputs the counter number it used (`predict_idx`), the pipeline carries it along with the branch, and it comes back as `update_idx`. This way the counter that made the prediction is the one that gets trained.

The table size of both predictors is set by the `IDX_BITS` parameter (default 4, which gives 16 counters).

## Verification

| Testbench | What it does |
|---|---|
| `tb_sat_counter.sv` | Directed test of the reset value, counting, and stopping at 0 and 3 |
| `tb_bimodal.sv` | Compares every prediction with a reference model: 3 directed and 1000 random branches |
| `tb_gshare.sv` | The same, with a model that also tracks the history |
| `tb_gshare_pipeline.sv` | Gshare with 4 branches waiting in the pipeline at once: 1004 predictions checked |

The reference models calculate the counter number with arithmetic (`/`, `%`) instead of copying the bit selection used in the design. All tests pass in Icarus Verilog.

**A bug found by the pipeline test:** the first version of gshare calculated the counter number again at update time. It passed `tb_gshare.sv`, which finishes each branch before starting the next, but failed 453 of 1004 checks in `tb_gshare_pipeline.sv`, because the wrong counter was trained. Carrying the index with the branch fixed it.

## Results

Wrong predictions over 1000 branches, using one branch address and 16 counters:

| Pattern | Bimodal | Gshare |
|---|---|---|
| Always taken | 0.0% | 0.0% |
| Alternating (taken, not taken) | 50.0% | 0.2% |
| Loop of 4 (taken 3 times, then not taken) | 25.0% | 0.1% |
| Random | about 50% | about 50% |

- **Alternating:** bimodal's counter moves between 2 and 3, so it always predicts "taken" and is wrong half the time. Gshare learns the pattern.
- **Loop of 4:** bimodal again always predicts "taken", so it misses every loop exit. Gshare recognises the history just before the exit.
- **Random:** there is no pattern to learn, so both are only guessing.

These are synthetic patterns, not traces from real programs.

## Running it

Requires [Icarus Verilog](https://github.com/steveicarus/iverilog).

```bash
# Counter
iverilog -g2012 -o t1 sat_counter.sv tb_sat_counter.sv && vvp t1

# Bimodal
iverilog -g2012 -o t2 sat_counter.sv bimodal.sv tb_bimodal.sv && vvp t2

# Gshare
iverilog -g2012 -o t3 sat_counter.sv gshare.sv tb_gshare.sv && vvp t3

# Gshare with several branches in the pipeline
iverilog -g2012 -o t4 sat_counter.sv gshare.sv tb_gshare_pipeline.sv && vvp t4

# Comparison
iverilog -g2012 -o compare sat_counter.sv bimodal.sv gshare.sv tb_compare.sv && vvp compare
```

## Limitations

- **History is updated late.** The history only changes when a branch finishes, so predictions made while other branches are waiting use a slightly old history. Real processors often update it with the predicted result straight away and restore it after a wrong guess.
- **Synthetic tests only.** The comparison uses one branch address, so it does not measure aliasing between branches.

## Possible next steps

- Update the history with the predicted result, and restore it after a wrong guess
- Compare different table sizes using `IDX_BITS`
- Test with branch traces from real programs
