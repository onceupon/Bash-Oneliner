# R01-T010: Compare `awk`, `grep`, and `sed` for "field starts with Linux"

## Commands Compared

- **Original (`awk`)**: `awk '$1 ~ /^Linux/'`
- **Naive (`grep`)**: `grep '^Linux'`
- **Fixed (`grep`)**: `grep -E '^[[:space:]]*Linux'`
- **Equivalent (`sed`)**: `sed -n '/^[[:space:]]*Linux/p'`

## Equivalence & Indentation Behavior

With default field splitting (`FS = " "`), `awk` strips leading spaces and tabs before assigning `$1`. As a result, `awk '$1 ~ /^Linux/'` matches lines whose first non-whitespace field starts with `Linux`, even when the line is indented.

By contrast, `grep '^Linux'` anchors `^` to the very first character of the line, so it misses any space- or tab-indented line. Prefixing the pattern with `^[[:space:]]*` in `grep -E '^[[:space:]]*Linux'` (and `sed -n '/^[[:space:]]*Linux/p'`) restores equivalence on indented lines.

> Note: On standard text lines, leading whitespace is spaces and tabs. Strictly speaking, `awk`'s default `FS=" "` splits on spaces, tabs, and newlines, while `[[:space:]]` also includes `\v`, `\f`, and `\r`.

### Fixture Verification (`work/R01-T010/fixture.txt`)

Fixture contents (10 lines, including `'Linux 6.1'`, `'   Linux indented'`, a tab-indented `'Linux'` line, `'linux lower'`, and `'GNU/Linux'`):

- `awk '$1 ~ /^Linux/'` matches **5 lines**:
  - `Linux 6.1`
  - `   Linux indented`
  - `\tLinux tabbed`
  - `  \tLinux mixed space and tab`
  - `LinuxMint 22`
- `grep '^Linux'` matches only **2 lines** (misses all 3 indented lines):
  - `Linux 6.1`
  - `LinuxMint 22`
- `grep -E '^[[:space:]]*Linux'` and `sed -n '/^[[:space:]]*Linux/p'` both match the exact same **5 lines** as `awk`.
- Non-matching lines skipped by all three equivalent commands: `linux lower`, `GNU/Linux`, `Ubuntu Linux`, whitespace-only line, and empty line.

Automated check (`bash work/R01-T010/check.sh`):
- Diffs `awk` vs `grep -E '^[[:space:]]*Linux'` and `awk` vs `sed -n '/^[[:space:]]*Linux/p'` on `work/R01-T010/fixture.txt`: both diffs are empty.
- Also confirms plain `grep '^Linux'` diverges from `awk` on the fixture.
- Exits `0`.

## 1,000,000-Line `hyperfine` Benchmark

### Environment

- **CPU model:** Apple M5 (`arm64`)
- **OS:** macOS 27.0.1 (`BuildVersion: 26A434`)
- **Shell / Locale:** `GNU bash, version 3.2.57(1)-release (arm64-apple-darwin26)`, `LANG=C.UTF-8`
- **Tool versions:**
  - `/usr/bin/awk`: `awk version 20200816`
  - `/usr/bin/grep`: `grep (BSD grep, GNU compatible) 2.6.0-FreeBSD`
  - `/usr/bin/sed`: macOS BSD `sed`
  - `hyperfine`: `2.0.0`

### Test File Generation & Parity Check

Generated `/tmp/bench_r01_t010.txt` by repeating `work/R01-T010/fixture.txt` 100,000 times (`1,000,000` lines, `12,500,000` bytes; `500,000` matching lines verified identical via `wc -l` across all three commands):

```bash
python3 -c 'data=open("work/R01-T010/fixture.txt").read(); open("/tmp/bench_r01_t010.txt","w").write(data*100000)'
hyperfine --warmup 3 --runs 15 \
  -n "awk"  "awk '\$1 ~ /^Linux/' /tmp/bench_r01_t010.txt" \
  -n "grep" "grep -E '^[[:space:]]*Linux' /tmp/bench_r01_t010.txt" \
  -n "sed"  "sed -n '/^[[:space:]]*Linux/p' /tmp/bench_r01_t010.txt"
```

### Results (`hyperfine --warmup 3 --runs 15`, Apple M5)

| Command | Mean ± σ [ms] | Min … Max [ms] | Memory [MiB] | Relative Speed |
| :--- | ---: | ---: | ---: | :--- |
| `grep -E '^[[:space:]]*Linux'` | `106.2 ± 2.3` | `103.8 … 112.9` | `1.4 ± 0.0` | `2.4x` faster (`-58.9%`) |
| `sed -n '/^[[:space:]]*Linux/p'` | `171.2 ± 9.5` | `155.9 … 187.7` | `1.3 ± 0.0` | `1.5x` faster (`-33.7%`) |
| `awk '$1 ~ /^Linux/'` | `258.2 ± 9.7` | `250.9 … 291.8` | `1.5 ± 0.0` | Baseline (`1.0x`) |

## Conclusion

- **`grep -E '^[[:space:]]*Linux'` is the fastest** (`106.2 ± 2.3 ms`), running **2.4x faster than `awk`** and **~1.6x faster than `sed`** on 1,000,000 lines while producing identical output on space/tab-indented inputs.
- `grep` avoids splitting each line into numbered fields (`$1`, `$2`, …) like `awk` does and avoids `sed`'s general line-cycle/pattern-space interpreter overhead.
- Plain `grep '^Linux'` is a subtle bug when matching a first field because it silently drops indented lines; always include `^[[:space:]]*` when replacing `awk '$1 ~ /^.../'`.
