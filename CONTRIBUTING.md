# Working on collate

| Folder | Holds |
|---|---|
| `rack.toml.wstemplate` | The can's name, toolchain, description and needs. Each commit writes `rack.toml` from it, with the commit's version: change this file, not `rack.toml` |
| `rack.toml` | The can's manifest. `rack lock` writes `MODULE.bazel` and `BUILD.bazel` from it |
| `src/`, `specs/`, `proofs/` | The can's source, what its contracts say, and their proofs |
| `conformance/` | The program that makes the files from CLDR, CLDR's tests, and the comparison with ICU |
| `limits/` | A crate that proves that it only allocates, and calls every public function of collate |
| `tools/` | `bazel.sh`, which builds those programs from this repository, and `mutants.sh`, which breaks the can in many ways and checks that the tests notice |

You need rack, the project tool of RattleRack, and its toolchain 0.33.440. Before a change is done:

```sh
rack lock && rack test        # every proof, and the tests
conformance/run.sh            # the files, CLDR's tests, and ICU's answers
(cd limits && ../tools/bazel.sh build //:limits)   # callers can prove their limits
tools/mutants.sh /tmp/collate-mutants              # the tests find defects
```

The can holds the first three rows, `README.md` and `LICENSE`: `rack can list` shows what is in it.

## How a comparison goes

| Step | Where |
|---|---|
| What both texts have in common at their start is skipped, back to a character that stands for itself | `src/text.rt`, `Orders::common` |
| A letter with its marks is taken apart, and the marks are put in order | `Reader::read_piece` |
| The longest sequence is looked up, in the language's file and then in the root's, and gives elements | `Reader::read`, `src/order.rt` |
| Punctuation is ignored, and scripts are moved | `src/collator.rt`, `Side::settled` |
| Base letters are compared as they come, and the accents, the case and the forms after them | `Collator::compare` |

`src/order.rt` has the form of the files at its head.

## Move to another version of CLDR

1. In `conformance/fetch.sh`, add the version with the SHA-256 of its archive.
2. Change the version in `conformance/run.sh`, both `README.md` and `src/lib.rt`. The can `unicoil` has to have the Unicode version that `make/` prints, or marks and letters of the newer one are not taken apart.
3. Run the four checks above. `make/` stops at a rule that it does not know: decide whether collate needs it.
