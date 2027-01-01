// Copyright 2027 The collate contributors
// SPDX-License-Identifier: Apache-2.0

// Writes how Node.js orders pairs of texts, for the files of orders that are named, made from the CLDR that Node.js has:
//
//   node record.js CLDR FILE...
//
// The texts are made of the characters that the rules of the language name, of Latin letters, marks, digits and signs. One of a pair
// is mostly the other with one character changed for a neighbour in the order, so that the pairs differ at every depth. The same
// numbers are drawn each time. Han characters that the rules do not name are left out: ICU has them by radicals and strokes, and
// collate by their numbers, as the browsers do.

'use strict';
const fs = require('fs');

const [cldr, ...files] = process.argv.slice(2);
if (!process.versions.cldr.startsWith('48.') || !process.versions.icu.startsWith('78.')) {
  throw new Error(`this Node.js has CLDR ${process.versions.cldr} and ICU ${process.versions.icu}, and not 48 and 78`);
}

let state = 12345;
function random(below) {
  state = (Math.imul(state, 1103515245) + 12345) >>> 0;
  return Math.floor((state / 2 ** 32) * below);
}
const pick = (list) => list[random(list.length)];

const settings = {
  variant: [60000, {}],
  base: [8000, { sensitivity: 'base' }],
  accent: [8000, { sensitivity: 'accent' }],
  case: [8000, { sensitivity: 'case' }],
  numeric: [12000, { numeric: true }],
  upper: [8000, { caseFirst: 'upper' }],
  lower: [8000, { caseFirst: 'lower' }],
  false: [8000, { caseFirst: 'false' }],
  ignore: [12000, { ignorePunctuation: true }],
  count: [8000, { ignorePunctuation: false }],
  'case,upper': [6000, { sensitivity: 'case', caseFirst: 'upper' }],
  'accent,numeric,ignore': [6000, { sensitivity: 'accent', numeric: true, ignorePunctuation: true }],
};

const common = [
  ...'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -_,.;:!?\'"()[]{}@*/\\&#%`^+<=>|~$',
  ...'äöüßéèêëñçøåæœþðđłıİąęóśźżčřšžůýÄÖÜÉÑÇØÅÆŒÞĐŁ·ŀﬁ²½Ⅳ①ａＡ',
  ...['ch', 'Ch', 'CH', 'll', 'LL', 'aa', 'Aa', 'ss', 'ae', 'oe', 'ue', 'th', '10', '9', '007', '12'],
  ...[0x300, 0x301, 0x302, 0x303, 0x308, 0x30a, 0x30c, 0x323, 0x327, 0x328, 0x331, 0x338, 0x345].map((code) => String.fromCodePoint(code)),
  ...'αβάΑжЖйабвгґєіїёאבגשׁابتةىآأپکی٣۴कखक़ाि्กขคเแ๑่가각나다힣각あいアイがガーぁァゝゞｱｶﾞㄅㄆ',
];
const han = /\p{Script=Han}/u;

/// The characters that the rules of a language name, those of imports too. Of a list with a short form, that alone.
function named(language, wanted, seen = new Set()) {
  const out = [];
  if (seen.has(language)) return out;
  seen.add(language);
  const text = fs.readFileSync(`${cldr}/common/collation/${language.replace('-', '_')}.xml`, 'utf8');
  for (const [, kind, alt, rules] of text.matchAll(/<collation[^>]*type=["']([a-z-]+)["']([^>]*)>\s*<cr><!\[CDATA\[([^]*?)\]\]>/g)) {
    if (!wanted.test(kind) || (!/alt=/.test(alt) && text.includes(`type='${kind}' alt='short'`))) continue;
    for (const [, name] of rules.matchAll(/\[import ([a-z]+)/g)) if (name !== 'und') out.push(...named(name, /standard|private/, seen));
    const plain = rules.replace(/#[^\n]*/g, '').replace(/\[[a-zA-Z]+[^\]]*\]/g, ' ').replace(/\\u([0-9A-F]{4})/g, (_, code) => String.fromCharCode(parseInt(code, 16)));
    for (const word of plain.split(/[\s&<=*|/'-]+/)) {
      const list = [...word].filter((c) => !/[\uFDD0\uFDD1\u200e\u200f]/.test(c));
      if (list.length > 1 && list.length < 9) out.push(list.join(''));
      out.push(...list);
    }
  }
  return [...new Set(out)];
}

/// What the file of orders is called in Node.js.
function collator(file, options) {
  if (file === 'root') return new Intl.Collator('en', options);
  const [, locale, kind] = file.match(/^(.*?)(?:-(search|phonebk|trad|compat|pinyin|stroke|eor|emoji))?$/);
  const language = locale === 'und' ? 'en' : locale;
  if (kind === 'search') return new Intl.Collator(language, { usage: 'search', ...options });
  const found = new Intl.Collator(kind ? `${language}-u-co-${kind}` : language, options);
  if (kind && found.resolvedOptions().collation !== kind) throw new Error(`Node.js has no ${file}`);
  return found;
}

let unsure = 0;
for (const file of files) {
  const language = file.split('-')[0];
  const kind = file.match(/-(search|phonebk|trad|compat|stroke|eor|emoji)$/)?.[1] ?? 'standard';
  const kinds = { phonebk: /phonebook|standard/, trad: /traditional|standard/, stroke: /stroke/, eor: /eor/, emoji: /emoji/, standard: /standard|pinyin|private-kana/ }[kind] ?? /./;
  let own = language === 'root' || language === 'und' ? [] : named(language, kinds);
  if (/^[a-z]+-[A-Z][A-Z]/.test(file)) own.push(...named(file.split('-').slice(0, 2).join('-'), kinds));
  if (kind === 'eor' || kind === 'emoji') own = named('root', kinds);
  // The rule for these has the sign of a comment.
  if (kind === 'emoji') own.push('#\u20e3', '#\ufe0f\u20e3', '*\ufe0f\u20e3', '1\ufe0f\u20e3');
  if (kind === 'search') own = own.filter((c) => !han.test(c));
  const plain = collator(file, {});
  const all = [...new Set([...common, ...own])].sort(plain.compare);
  const places = new Map(all.map((text, index) => [text, index]));
  const draw = () => (own.length && random(2) ? pick(own) : pick(common));
  const near = (text) => all[Math.max(0, Math.min(all.length - 1, places.get(text) + random(9) - 4))];
  for (let [name, [count, options]] of Object.entries(settings)) {
    const { compare } = collator(file, options);
    const lines = [`order ${file} ${name}`];
    while (lines.length <= count) {
      const a = Array.from({ length: 1 + random(5) }, draw);
      let b = a.slice();
      for (let changes = random(2) + 1; changes > 0; changes--) {
        const at = random(b.length);
        const way = random(10);
        if (way < 6) b[at] = near(b[at]);
        else if (way < 7) b.splice(at, 1);
        else if (way < 8) b.splice(at, 0, draw());
        else if (way < 9) b.reverse();
        else b = Array.from({ length: 1 + random(5) }, draw);
        if (!b.length) b = [draw()];
      }
      const [x, y] = [a.join(''), b.join('')];
      // ICU skips what two texts have in common at their start, and then counts a mark after punctuation that is ignored, or the last
      // digit of a number by itself. Characters that count for nothing and differ keep it from that.
      const order = compare('\u0001' + x, '\u0002' + y);
      // The same texts taken apart are equal to these, by Unicode and by ECMA-402. Where ICU has another answer for them, it has none.
      if (order !== compare('\u0001' + x.normalize('NFD'), '\u0002' + y.normalize('NFD'))) {
        unsure++;
        count--;
        continue;
      }
      lines.push(`${order < 0 ? '<' : order > 0 ? '>' : '='}\t${x}\t${y}`);
    }
    process.stdout.write(lines.join('\n') + '\n');
  }
}
process.stderr.write(`${unsure} pairs left out, which ICU orders otherwise when they are taken apart\n`);
