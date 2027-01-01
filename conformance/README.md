# Conformance

`run.sh` makes collate's files from Unicode CLDR, runs CLDR's own tests, and compares collate with ICU, as Node.js has it. `run.sh --files` only makes the files. It needs an installed Rattle toolchain 0.33.440, `curl`, `unzip` and,
for the comparison, a Node.js with ICU 78. None of this folder is part of the can.

| | |
|---|---|
| `languages.txt` | The languages that files are made for, with all their regions |
| `fetch.sh` | Downloads CLDR, checked by SHA-256, and keeps what `make/` and the tests read |
| `make/` | Makes the files. It stops at any rule, setting or kind of order that it does not know |
| `record/` | The cases: what Node.js says of each pair of texts |
| `src/` | Compares, and prints pairs that have another answer. `bazel-bin/conformance time data/files` shows how long collate takes |

## What is compared

**CLDR's tests:** `CollationTest_CLDR_NON_IGNORABLE_SHORT.txt` and `CollationTest_CLDR_SHIFTED_SHORT.txt` of CLDR 49, in which each line comes after the one before. 30 lines of each are left out: they have half a surrogate pair,
which is no character.

**ICU:** every file, and the root, with each strength, case first, numbers by value, punctuation ignored or not, and some of these together. The texts have up to five of the characters that a language's rules name, or of the letters,
marks, digits and signs of 13 scripts. One of a pair is mostly the other with one or two characters changed for neighbours in the order, so that the pairs differ at every depth.

**Node.js has CLDR 48, and collate 49.** So the comparison is made with files of CLDR 48.2, which `make/` makes in the same way. Then what differs is the code and not the data.

## What is not

- **Han characters that no rule names.** ICU has them by radicals and strokes.
- **What ICU says of two texts at once.** ICU skips what they have in common at their start. Then it counts a mark after ignored punctuation, which it does not in other pairs of the same texts. Each text is given to ICU behind another
  character that counts for nothing, so that they have nothing in common.
- **Pairs that ICU orders otherwise when they are taken apart,** 35 of all. Unicode and ECMA-402 say that `è` with an ogonek is the same text however it is composed. In Swedish, ICU has one form after `z` and the other beside `e`.
