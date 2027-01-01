#!/bin/bash
# Copyright 2027 The collate contributors
# SPDX-License-Identifier: Apache-2.0

# Shows that collate's tests find defects: breaks one thing in each of many copies of the can, and checks that the test named for it
# fails. The copies are packages of one build, which runs JOBS actions at a time (default 4).
#
#   tools/mutants.sh WORK [NAME...]
#
# WORK, which must not exist, gets the copies and the logs. NAMEs run only those mutants. The tests run with proofs off, since the
# contracts say nothing of results and the proofs would accept these defects.

set -euo pipefail
# Bytes and not characters: bash finds text in a large file many times faster so.
export LC_ALL=C
root=$(dirname "$(dirname "$(realpath "$0")")")
[ $# -ge 1 ] || { echo "usage: $0 WORK [NAME...]" >&2; exit 2; }
[ ! -e "$1" ] || { echo "error: $1 exists" >&2; exit 1; }
mkdir -p "$1"
work=$(realpath "$1")
shift
only=" $* "
names=()
tests=()

# copy NAME: a package with the can's code, whose proofs are off.
copy() {
  mkdir "$work/$1"
  cp -r "$root/src" "$root/specs" "$root/proofs" "$work/$1/"
  sed -E 's/^(rattle_library|rattle_test)\($/&\n    proved = False,/' "$root/BUILD.bazel" > "$work/$1/BUILD.bazel"
}

# mutant NAME TEST FILE OLD NEW: OLD must be in FILE exactly once.
mutant() {
  local name=$1 test=$2 file=$3 old=$4 new=$5 source none
  source=$(cat "$root/src/$file"; echo .)
  source=${source%.}
  none=${source//"$old"/}
  [ "$none" != "$source" ] || { echo "error: $name: $file has no such text" >&2; exit 1; }
  [ ${#none} = $((${#source} - ${#old})) ] || { echo "error: $name: $file has that text more than once" >&2; exit 1; }
  grep -F "fn $test()" "$root/src/tests.rt" > /dev/null || { echo "error: $name: there is no test $test" >&2; exit 1; }
  [ "$only" = "  " ] || [[ $only == *" $name "* ]] || return 0
  names+=("$name")
  tests+=("$test")
  copy "$name"
  printf '%s' "${source/"$old"/"$new"}" > "$work/$name/src/$file"
}

sed -E '/^local_path_override\($/,/^\)$/d' "$root/MODULE.bazel" > "$work/MODULE.bazel"
copy unbroken

# The file.
mutant magic a_damaged_file_is_refused_or_gives_some_order order.rt '        if order.at(0) != MAGIC {' '        if order.at(0) == 0 {'
mutant whole-numbers a_damaged_file_is_refused_or_gives_some_order order.rt 'order.bytes.len() % 4 != 0 || ' ''
mutant length a_damaged_file_is_refused_or_gives_some_order order.rt ' || order.at(1) as usize != order.bytes.len() / 4' ''
mutant first-han characters_that_no_order_names_stand_by_their_numbers order.rt 'start = self.at(range.saturating_add(2));' 'start = 0xa000_0000;'
mutant han-range characters_that_no_order_names_stand_by_their_numbers order.rt 'self.at(range) <= code && code <=' 'self.at(range) <= code && code <'
mutant unnamed characters_that_no_order_names_stand_by_their_numbers order.rt '.wrapping_add(code.wrapping_mul(16))' ''
mutant moved a_language_changes_what_it_names order.rt '            if from <= primary && primary <= to {' '            if from <= primary && primary < from {'
mutant moved-where a_language_changes_what_it_names order.rt 'primary.wrapping_sub(from).wrapping_add(' 'primary.wrapping_add('
mutant long-list letters_come_before_accents_and_these_before_forms order.rt 'for index in 0..(self.at(place) as usize).min(MOST_ELEMENTS) {' 'for index in 1..(self.at(place) as usize).min(MOST_ELEMENTS) {'
mutant short-tertiary letters_come_before_accents_and_these_before_forms order.rt 'let tertiary = self.at((self.at(8) as usize).saturating_add(place % 64));' 'let tertiary = self.at(self.at(8) as usize);'
mutant needs-before a_language_changes_what_it_names order.rt '            if found == code {' '            if false {'
mutant needs-below a_language_changes_what_it_names order.rt 'low = middle.saturating_add(1);' 'return false;'
mutant search-below each_of_many_sequences_is_found_and_the_longest_counts order.rt 'Ordering::Less => low = middle.saturating_add(1),' 'Ordering::Less => return None,'
mutant search-above each_of_many_sequences_is_found_and_the_longest_counts order.rt 'Ordering::Greater => high = middle,' 'Ordering::Greater => return None,'
mutant search-order each_of_many_sequences_is_found_and_the_longest_counts order.rt 'self.at(next).cmp(&number)' 'number.cmp(&self.at(next))'
mutant search-last each_of_many_sequences_is_found_and_the_longest_counts order.rt 'let mut high = group.count;' 'let mut high = group.count.saturating_sub(1);'
mutant search-part each_of_many_sequences_is_found_and_the_longest_counts order.rt '            if order != Ordering::Equal {
                return order;' '            if order == Ordering::Less {
                return order;'

# Reading a text.
mutant common-mark a_sequence_is_a_letter_of_its_own text.rt '            same = same.saturating_add(1);' '            same = same.saturating_add(2);'
mutant common-sequence a_language_changes_what_it_names text.rt 'self.own.map_or(false, |own| own.needs_before(first))' 'false'
mutant own-first a_language_changes_what_it_names text.rt '            if let Some(entry) = own.entry(c) {' '            if let (Some(entry), true) = (own.entry(c), self.orders.root.entry(c).is_none()) {'
mutant decomposed a_sequence_is_a_letter_of_its_own text.rt "        if c < '\u{c0}' {" "        if c < '\u{2000}' {"
mutant marks-sorted marks_stand_in_the_order_of_their_classes text.rt '    marks.sort();' ''
mutant marks-stable marks_stand_in_the_order_of_their_classes text.rt 'marks.push((part.class, place, part.c));' 'marks.push((part.class, 0, part.c));'
mutant sequence-used a_sequence_is_a_letter_of_its_own text.rt '        self.take(length);
        if count > 0 {' '        if count > 0 {'
mutant sequence-before a_sequence_is_a_letter_of_its_own text.rt 'let Some(start) = self.at.checked_sub(group.before.saturating_add(1)) else' 'let Some(start) = self.at.checked_sub(group.before.saturating_add(2)) else'
mutant taken-again a_mark_that_a_sequence_has_taken_is_in_no_other text.rt 'Some(part) if !(is_after && part.is_used) =>' 'Some(part) =>'
mutant longest each_of_many_sequences_is_found_and_the_longest_counts text.rt 'let group = order.group(place, index);' 'let group = order.group(place, count.saturating_sub(index).saturating_sub(1));'
mutant not-taken a_sequence_can_skip_marks text.rt '                taken.pop();' ''
mutant skipping a_sequence_can_skip_marks text.rt '        if count > 0 {
            found' '        if false {
            found'
mutant skipped-used a_sequence_can_skip_marks text.rt '                    used.is_used = true;' ''
mutant skipped-next a_sequence_can_skip_marks text.rt '                index = index.saturating_add(1);' '                index = index.saturating_add(part.step);'
mutant blocked a_sequence_can_skip_marks text.rt '                index = index.saturating_add(part.step);' '                index = index.saturating_add(1);'
mutant skipped-letter a_sequence_can_skip_marks text.rt '            if part.class == 0 {
                break;' '            if false {
                break;'
mutant zeros numbers_count_by_their_value text.rt '            if digit > 0 || !digits.is_empty() {' '            if true {'
mutant first-zero numbers_count_by_their_value text.rt '        if first > 0 {' '        if true {'
mutant number-length numbers_count_by_their_value text.rt '0x0f03_0000u32.wrapping_add(length)' '0x0f03_0000u32'
mutant number-digits numbers_count_by_their_value text.rt '0x0f04_0000u32.wrapping_add(digit)' '0x0f04_0000u32'

# Comparing.
mutant strength-accent a_strength_leaves_out_what_is_weaker collator.rt '        if self.strength >= Strength::Accent {
            let order' '        if true {
            let order'
mutant strength-form a_strength_leaves_out_what_is_weaker collator.rt 'if self.strength >= Strength::Form { self.forms(a).cmp(&self.forms(b)) } else { Ordering::Equal }' 'self.forms(a).cmp(&self.forms(b))'
mutant case-level a_strength_leaves_out_what_is_weaker collator.rt '        if self.has_case_level {
            let order' '        if false {
            let order'
mutant case-upper a_strength_leaves_out_what_is_weaker collator.rt '3u16.wrapping_sub(case)' 'case'
mutant forms-case capitals_can_come_first collator.rt 'CaseFirst::Lower => element.tertiary,' 'CaseFirst::Lower => element.tertiary % 0x4000,'
mutant forms-upper capitals_can_come_first collator.rt 'CaseFirst::Upper => element.tertiary ^ 0xc000,' 'CaseFirst::Upper => element.tertiary,'
mutant forms-alone capitals_can_come_first collator.rt 'element.tertiary.wrapping_add(0x4000),' 'element.tertiary ^ 0xc000,'
mutant setting-upper capitals_can_come_first collator.rt 'settings & 2 != 0' 'settings & 16 != 0'
mutant setting-lower capitals_can_come_first collator.rt 'settings & 4 != 0' 'settings & 16 != 0'
mutant setting-backwards accents_can_count_from_the_end collator.rt 'settings & 1 != 0' 'false'
mutant setting-ignores punctuation_can_be_ignored collator.rt 'settings & 8 != 0' 'false'
mutant backwards-common accents_can_count_from_the_end collator.rt 'if self.is_backwards || self.ignores_punctuation' 'if self.ignores_punctuation'
mutant numeric-common numbers_count_by_their_value collator.rt ' || self.orders.is_numeric { 0 }' ' { 0 }'
mutant ignoring-common punctuation_can_be_ignored collator.rt ' || self.ignores_punctuation || self' ' || self'
mutant ignoring-mark punctuation_can_be_ignored collator.rt '            if element.primary != 0 {
                self.is_ignoring' '            if true {
                self.is_ignoring'
mutant ignoring-separator punctuation_can_be_ignored collator.rt 'element.primary > SEPARATOR && ' ''
mutant ignoring-last punctuation_can_be_ignored collator.rt 'element.primary <= self.collator.last_variable' 'element.primary <= 0x0cff_ffff'
mutant key-base a_strength_leaves_out_what_is_weaker collator.rt '        if self.strength >= Strength::Form {
            push_weights' '        if true {
            push_weights'
mutant key-end capitals_can_come_first collator.rt '    out.extend_from_slice(&[0, 0]);' ''

status=0
(cd "$work" && "$root/tools/bazel.sh" test --keep_going --jobs="${JOBS:-4}" --test_output=errors //...) > "$work/build.log" 2>&1 || status=$?
(cd "$work" && "$root/tools/bazel.sh" shutdown)

# fails NAME TEST: whether the test failed on that copy.
fails() {
  grep -E "^FAILED +collate::tests::$2(:|$)" "$work/bazel-testlogs/$1/collate_test/test.log" > /dev/null
}

# Without a defect every test has to pass, or a failure would say nothing. Bazel's status is 3 when only tests fail.
[ "$status" = 0 ] || [ "$status" = 3 ] || { echo "error: the build ended with $status and not with failed tests: see $work/build.log" >&2; exit 1; }
grep -E '^//unbroken:collate_test .*PASSED' "$work/build.log" > /dev/null ||
  { echo "error: the tests do not pass on the code as it is: see $work/build.log" >&2; exit 1; }

missed=0
for i in "${!names[@]}"; do
  if fails "${names[i]}" "${tests[i]}"; then
    echo "found   ${names[i]}: ${tests[i]} fails"
  else
    echo "MISSED  ${names[i]}: ${tests[i]} does not fail"
    missed=1
  fi
done
[ $missed = 0 ] || exit 1
echo "every defect was found: ${#names[@]}"
