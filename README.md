# collate

Sorts texts as a language does, for Rattle programs: the Unicode Collation Algorithm with the orders of Unicode CLDR 49. In Swedish `ö` comes after `z`, in German beside `o`, and in a German phone book it is `oe`.

```rattle
use collate::{Collator, Order};

/// Sorts names as a language does. `root` and `own` are files that conformance/run.sh makes, `own` such as `sv`.
fn sort(names: &mut Vec<String>, root: &Order, own: Option<&Order>) {
    let collator = Collator::new(root, own).numeric(true);
    names.sort_by(|a, b| collator.compare(a, b));
}
```

## Interface

```rattle
impl Order {
    pub fn read(bytes: Vec<u8>) -> Result<Order, OrderError>;
}

// Clone and Copy.
impl<'a> Collator<'a> {
    pub fn new(root: &'a Order, own: Option<&'a Order>) -> Collator<'a>;
    pub fn strength(self, strength: Strength) -> Collator<'a>;
    pub fn case_level(self, has_case_level: bool) -> Collator<'a>;
    pub fn case_first(self, case_first: CaseFirst) -> Collator<'a>;
    pub fn numeric(self, is_numeric: bool) -> Collator<'a>;
    pub fn ignore_punctuation(self, ignores_punctuation: bool) -> Collator<'a>;
    pub fn is_case_first(&self) -> CaseFirst;
    pub fn is_ignoring_punctuation(&self) -> bool;
    pub fn compare(&self, a: &str, b: &str) -> Ordering;
    pub fn sort_key(&self, text: &str) -> Vec<u8>;
}

// These: Clone, Copy, Debug, PartialEq, Eq. Strength also PartialOrd and Ord, the error also Display and Error.
pub enum Strength { Base, Accent, Form }
pub enum CaseFirst { Off, Lower, Upper }
pub enum OrderError { NotAnOrder, Damaged }
```

## What each does

**The files.** The can holds no order. `conformance/run.sh --files` makes them from CLDR: `root`, which most languages share, and one for each that changes something, named as `da`, `fr-CA`, `es-trad`,
`de-phonebk` or `zh-stroke`. A language without a file, as English, French or Italian, sorts by `root` alone. Together they have 1.3 MB for 24 languages, and `root` 350 KB of that.

- **`Order::read`** takes the bytes of a file. The can reads no file itself.
- **`Collator::new`** takes the root's order and that of a language. What the language has as its custom is set: in Danish capitals first, in Thai no punctuation, in Canadian French accents compared from the end.
- **`strength`** says which differences count: `Base` letters alone, `Accent` these too, `Form` all, which is the default.
- **`case_level`** makes case count with any strength: with `Base`, `a` and `A` differ, and `a` and `á` are equal.
- **`case_first`** says which of `a` and `A` comes first, and **`numeric`** puts `2` before `10`, in the digits of any script.
- **`ignore_punctuation`** takes spaces and punctuation for nothing. Other signs, as `+` or `€`, still count.
- **`compare`** says which text comes first. Texts that differ only in how their characters are composed are equal.
- **`sort_key`** gives bytes that are in the order of their texts, for the same settings. Sorting by them is faster when each text is compared many times.

| Error | When |
|---|---|
| `NotAnOrder` | The bytes do not begin as a file of collate |
| `Damaged` | The file is shorter or longer than it says |

A file that is damaged within gives a wrong order, and nothing worse.

## Limits

`compare` skips what both texts have in common at their start, and ends at the first base letter that differs. Otherwise both functions take time and memory in proportion to the length of the texts, whatever is in them:

- **Marks.** A letter can have any number of them, and they have to be put in order. They are sorted once, and a few more steps for each letter find a sequence that skips some: of each of Unicode's classes only the first mark
  can belong to it, and a step goes over the rest of the class. So 200,000 marks on one letter take twice as long as 100,000.
- **Sequences,** such as the Czech `ch`. A character is in 247 at most, the long mark of Japanese, and each is tried. That is the slowest text: about thirty times as slow per character as the quickest.

A number may have any length. Of two numbers with more than 65,535 digits each, the first digit that differs decides.

## What is proved

`rack build` checks these claims, with Rattle toolchain 0.33.440.

- **Total:** every function ends and does not panic, for every file and every text. That does not cover running out of memory.
- **In bounds:** every index, slice and sum.
- **Nothing beside their results:** the functions allocate, and read and write no file, clock or device (`specs/Allows.antt`).

**Only tested:** that the order is right. `conformance/run.sh` goes through CLDR's two tests of the root's order, 210,156 texts each, and compares 36 orders with ICU, as Node.js has it, on 5,167,965 pairs of texts with 12 settings.
None differs.

Rattle is experimental research software: a proof is checked by that toolchain, under the assumptions that the toolchain's proof report
states. A program built with proofs off has only the tests.

## Standard

[UTS #10](https://www.unicode.org/reports/tr10/), the Unicode Collation Algorithm, with the root order and the languages of [UTS #35, part 5](https://www.unicode.org/reports/tr35/tr35-collation.html), version 49, which is of Unicode 18.0.0.

- Han characters that a language does not list stand by their numbers, as in browsers. ICU can also have them by radicals and strokes.
- Chinese has the characters in use by their sound or their strokes, CLDR's short lists, as browsers do.
- A fourth strength, which tells Hiragana from Katakana in Japanese, does not exist: there they are equal.

## What it does not do

- Find the file for a language tag.
- Search a text for another. The files named `-search` say which letters are the same for that.
- CLDR's orders by Zhuyin and by radicals, the European one, that of emoji and that of Korean by first consonants.

## Licence

Apache-2.0. The can holds nothing of CLDR. The files that `conformance/run.sh` makes come from it, and are under the Unicode License V3: ship its text with them.
