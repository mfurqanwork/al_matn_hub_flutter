# Hasanat tracking (part 1 of 3): design

Date: 2026-12-08 · Target release: v1.5.0

## Why

The app should reward the good the user does in it: reciting Quran, reading duas and adhkar, and reading hadith. The reward is shown as hasanat, taken from what authentic hadith say, with the source of every number shown. The point is encouragement: a page the user wants to come back to every day. The numbers have to be honest. A reward amount the texts do not give must never be presented as if they did.

The feature is three parts, released one after another:

1. **Tracking** (this document): record deeds, apply the sourced rules, the Hasanat page, and cheat protection.
2. **Habits:** a daily goal (our default, customisable), levels (a minimum that keeps the streak plus a bigger ring for doing more), and a streak with a weekly freeze.
3. **Rewards:** Noor spent in a small shop, a profile with unlockable avatars and banners, badges and achievements, all in custom Islamic-art SVGs.

Part 1 must record everything parts 2 and 3 will need, including which pages, duas and hadith were read and when, and the Noor earned.

## Goals

- Every counted deed is stored as its own entry, and totals are worked out from that history (approach A, chosen by the user).
- The hasanat total uses only rules backed by a hadith that Albani grades sahih or hasan (the user's choice of grading standard). Where other scholars disagree with his grading, the rule's source note says so.
- The Quran earns exactly 10 × the letters on each page, from a bundled 604-page table. It does not use an average.
- Deeds with no stated amount (duas without a stated number, each hadith read) earn 10 under the general rule: "a good deed that is carried out is written as ten" (Bukhari 6491, Muslim 131). The user chose this. It is always labelled "general rule", and the page shows "From stated amounts" and "From the general rule" as separate lines.
- Cheat protection: a page, dua or hadith counts only after a reading time set by its length. Counter taps faster than the words can be said do not count.
- Noor, a currency separate from hasanat, is earned and stored now. It is spent in part 3.
- New icons in the app's emerald-and-gold style: Duas (gold raised hands in an emerald arch), Hadith (scroll), Hasanat (eight-pointed star) and Noor (lantern). The Duas and Hadith icons also replace those tabs' icons in the bottom bar.

## Non-goals (this part)

- Streaks, goals, levels, the shop, the profile and badges. Those are parts 2 and 3. This part only stores the data they need.
- Counting deeds outside the app, such as prayer, fasting or charity.
- Backup and export of the history. It's a possible later Settings item.
- Counting anything read before this release.

## Anti-goals (a failure even if it works)

- A reward number shown as if from a hadith when no hadith gives it.
- Hasanat being spent, going down, or being traded for anything. Only Noor is spent.
- Comparison with other people: no leaderboards, sharing of totals or accounts. Scholars warned that counting deeds can breed pride, so the tally stays private on the phone.
- Faces or living beings in any of the art.
- Rewarding swiping through pages.

## Constraints

- Offline, on-device only. Flutter 3.41, Riverpod 3, go_router, Hive (already used by Hadith), and flutter_svg.
- The existing readers are all `PageView`s with `onPageChanged`:
  - Quran: `quran_reader_screen.dart` (QCF pages, 1–604);
  - Hadith: `hadith_reader_screen.dart`;
  - Duas: `dua_reader_screen.dart`, which has a `TapCounter` and calls `markRead` when an adhkar dua's repeats are done or the user moves past it.
- The Hisnul Muslim data (`assets/duas/hisnul_muslim.json`) is built by `tool/build_duas.dart`. Each dua has `id`, `arabic`, `english`, `repeat` and `reference`.
- For letter counting, the Quran text comes from `qcf_quran_plus` (already a dependency; see "How letters are counted"). The `quran` package's Simple text is not used.
- Keep CRLF files CRLF.
- Follow the project's release flow: PR, CHANGELOG, a version bump to 1.5.0, then tag.

## Approaches considered

- **A. History of every deed (chosen).** One entry per counted deed. Totals and breakdowns are derived from the history. The later parts' streaks, levels and achievements can look back over it, and a corrected rule can be recalculated over the past. Size is trivial: about 20 bytes per entry, so well under 1 MB for a year of heavy use.
- **B. Daily totals only.** Smaller, but it loses which pages, duas and hadith were read. Achievements could not look back, and corrections could not be applied. We would end up rebuilding it as A.

## The rules

The rules live in a bundled data file, `assets/hasanat/rules.json`, not in code, so a scholar can check them in one place. Each rule has:

- `id`;
- `title`;
- `kind`: `stated` or `general`;
- the amount, with its unit;
- the hadith wording (short English);
- the reference;
- the grade, with the grader;
- a note on any disagreement;
- a sunnah.com link where one exists;
- a version number.

The Sources tab shows the rules exactly as they appear in this file.

| Rule id | Applies to | Amount | Source | Grade |
|---|---|---|---|---|
| `quran.letter` | Each Quran page counted; each Quranic dua (see below) | 10 per letter | Tirmidhi 2910 (Ibn Mas'ud: "Alif-Lam-Mim is not one letter…") | Sahih (Albani, Shakir) |
| `dhikr.tasbih100` | Dua #258 completed (100 taps). Its `arabic` field is the hadith itself; the words recited are "سبحان الله". | 1,000 | Muslim 2698 | Sahih |
| `dhikr.tahlil100` | Dua #93 completed (×100 "La ilaha illallah wahdahu…") | 100 | Bukhari 3293, Muslim 2691 | Sahih |
| `dhikr.tahlil.morningEvening` | Dua #92 completed (its counter is 10 taps), in the morning or evening adhkar | 10 | Abu Dawud 5077 (once in the morning → 10 hasanat). The note says that Ahmad's narration (hasan per Ibn Baz) gives 100 for ten times, and that we count the smaller sahih amount. It's credited when the counter completes; the "once if lazy" option isn't counted separately (my call). | Sahih (Albani) |
| `general.deed` | Any other dua completed (per repetition); each hadith read | 10 per repetition, 10 per hadith | Bukhari 6491, Muslim 131 ("whoever intends a good deed and does it, Allah writes it as ten up to seven hundred…"). Labelled "general rule: we count one dua / one hadith as one good deed". | Sahih |

Notes:

- **Dua #255:** it earns `general.deed`, not a stated amount (my call). Its Arabic is the ten-times hadith, the reward of freeing four of Isma'il's descendants, which gives no hasanat number. Its English, though, is the hundred-times hadith. That mismatch is a data error to fix in `tool/build_duas.dart`, so the English matches the Arabic.
- **How often a deed can earn (the user's decision):** every completed reading earns, with no daily or per-session limit. That holds for every rule: Quran pages, Quranic duas, duas with a stated amount, the general rule, and hadith. The reading-time gates in "Cheat protection" are the only limit.
- **General rule per repetition (the user's decision):** `general.deed` counts each repetition as one good deed. A dua with `repeat` 3 earns 30 when its counter completes, and a single dua earns 10. Stated rules keep their own amount: #258 earns 1,000 for its 100 taps, not 100 × 10 on top. Quranic duas earn letters × 10 × repeats.
- **Combined tasbih split into separate counters (the user's decision):** two entries combine several counted phrases into one counter. `tool/build_duas.dart` splits each into its own counter, in order:
  - **#69 (after prayer, Muslim 597):** `69a` سبحان الله ×33, `69b` الحمد لله ×33, `69c` الله أكبر ×33, `69d` "La ilaha illallah wahdahu…" ×1.
  - **#106 (before sleeping, Bukhari and Muslim):** `106a` سبحان الله ×33, `106b` الحمد لله ×33, `106c` الله أكبر ×34.
  
  Each part keeps the original reference and earns under the general rule per repetition, so after-prayer tasbih is 100 × 10 = 1,000. Favourites saved under `69` or `106` move to the first part.
- **Market dua:** the marketplace dua (Tirmidhi 3428, a million; hasan per Albani, weak per Darussalam and Zubair Ali Zai) is not in the app's dua data today. If it is added, it gets a `stated` rule at 1,000,000, with the disagreement in its note.
- **Rewards stated in words:** some duas promise a reward that is not hasanat, such as the salawat's "ten blessings, ten sins forgiven, ten ranks raised" (Nasa'i 1296–1297). They earn `general.deed`, and the deed detail shows the dua's own `reference` text so the promised reward is visible in words.
- **Adding a stated rule:** a new `stated` rule needs a hadith that Albani grades sahih or hasan and that gives a number. Other dua ids with stated amounts may exist. The builder scans the `reference` fields for amounts and adds only those meeting that bar.
- **Quranic duas:** a dua whose Arabic is verbatim Quran, such as Ayat al-Kursi (#75), the three Quls (#76) or the "Rabbana…" duas, earns `quran.letter` on its letters × repeats instead of `general.deed`. `tool/build_duas.dart` detects these at build time by matching normalised text against the `quran` package's verses. It stores the result on the dua as `quranLetters` (the letter count of the Quranic part).

## How letters are counted (my call; the sources give no fixed method)

- **Source text:** the Uthmani (KFGQPC Hafs) `aya_text` in `qcf_quran_plus`'s `lib/src/data/quran_data.dart`, using its `page` field. Those are the same QCF pages the reader shows. The `quran` package is not used, because it holds the Simple text, which has no alef wasla and puts a basmala at the start of 112 surahs.
- **Checked on 2026-12-08 with the rule below:**
  - 6,236 verses and 604 pages;
  - a total of 325,387 letters;
  - al-Fatiha (page 1): 139;
  - average page: 539;
  - shortest page: 139 (page 1), and page 604 has 198;
  - longest page: 693 (page 552).
- **What counts as a letter:** a character in U+0621–U+063A, U+0641–U+064A, or U+0671 (alef wasla).
- **What doesn't count:** diacritics, shadda and sukun, the dagger alef (U+0670), small high signs, tatweel, ayah numbers and spaces.
- **Shadda:** a letter with a shadda counts once.
- **Opening letters:** letters like Alif-Lam-Mim count as their written letters (three), per the hadith.
- **Basmala:** it counts only where it is a verse (1:1). Surah-start basmalas aren't verse text.
- **Bundled table:** `tool/build_quran_letters.dart` writes `assets/quran/page_letters.json`, giving each of the 604 pages its letter count. Counting is done once, at build time.
- **Sanity check:** a test asserts that the whole-Quran total falls within the published 320,000–330,000 range, that the total is exactly 325,387, and that page 1 is 139. If the total misses, the counting rule or the data has changed. Do not adjust the numbers to fit.

## Cheat protection

All reading time counts only while the app is in the foreground and that item is on screen. A deed is never recorded silently or retroactively.

- **Quran page:** the minimum time is 45 s × (page letters ÷ 539), with a floor of 8 s. Page 1 takes about 12 s, and page 552 about 58 s. Short Juz 30 pages and the opening pages therefore need less time. The page counts when the user leaves it, forward, back or out of the reader, after the minimum has passed. If they leave earlier, nothing is recorded and no message is shown. Re-reciting the same page later counts again.
- **What a dua's "letters" means:** the letters of the words actually recited, not the whole `arabic` field. That field can hold a surrounding hadith (#258), an instruction like "(مائة مرة إذا أصبح)" (#93), or the isti'adha (#75).
  - **Duas with repeats:** there are 20 duas with `repeat` > 1 today, plus the seven split parts of #69 and #106. `tool/build_duas.dart` carries a hand-curated `recitedLetters` for each of them. Curating them is part of this work.
  - **Every other dua:** uses the letters of its full `arabic` field, with bracketed instructions removed.
- **Dua with repeats (adhkar counter):**
  - Each tap must come at least (recited letters ÷ 15) seconds after the previous one, and never less than 0.3 s.
  - Faster taps don't advance the counter (my call). This is a change to the existing counter.
  - The dua counts when the counter reaches its repeat count. A partial count earns nothing, and the stated rewards need the full number.
- **Dua without repeats:** it counts on moving past it after (letters ÷ 12) seconds, and never less than 3 s.
- **Hadith:**
  - It counts on moving past it after (English characters ÷ 17) seconds, kept between 5 and 90 s. That's roughly 200 words per minute; the Arabic includes the long chain of narrators, so English length is the fairer measure.
  - Every reading counts, including a hadith read again.
- **Adhkar set:** finishing every dua in a morning or evening set records an `adhkarSet` deed. It earns Noor only, because the duas inside it already earned their hasanat.
  - **What counts as finished (my call):** every dua in the set has been recorded as a deed within the current adhkar session, using the existing Fajr–Asr and Asr–Fajr windows. Swiping past a dua without its reading time doesn't finish it.
  - **Which day it lands on:** the day it was finished. Every deed is dated to when it was recorded.
- **Time source:** all times come from an injected `Clock`, so tests can control it.

## Data

- **Hive box `deeds`, append-only:** each entry holds
  - `t`: epoch milliseconds;
  - `day`: the local date key, `yyyy-mm-dd`; the day runs from local midnight to midnight;
  - `kind`: `quranPage`, `dua`, `hadith` or `adhkarSet`;
  - `ref`: for example `p23`, `d258`, `bukhari:1` or `morning`;
  - `rule`: a rule id;
  - `units`: always the letters recited: the page's letters for a page, recited letters × repeats for a dua, and the English character count for a hadith;
  - `h`: hasanat;
  - `n`: Noor.
- **Totals:** worked out in memory from `deeds` when the store opens: per day, split by source (Quran, Duas, Hadith) and by `stated` versus `general`. A year of heavy use is about 20,000 entries. A cached totals box is added only if this proves slow.
- **Recalculation:** if `rules.json`'s version changes, re-map every entry from its `kind` and `ref` to the rule that now applies, and recalculate `h` from `units`, then rebuild `deedTotals`. This way a dua that gains a stated rule later is credited for the past too.
  - **Totals can go down (my call):** a correction can lower past totals. The Sources tab then shows "Rules updated on <date>". This doesn't break the "hasanat never go down" anti-goal, which is about spending, not about correcting an error honestly.
- **Noor rates (starting values, to be tuned in part 3):**
  - Quran page: 1
  - dua: 1
  - hadith: 1
  - adhkar set: +5

## Screens

- **Home:** a green card in the Continue Reading banner's style. It shows the Hasanat icon, "Today's hasanat" with the number, and "View ›". It opens `/hasanat`. Its position among the Home cards is the builder's call, following the existing Home layout.
- **Hasanat page `/hasanat`** (layout C, chosen by the user):
  - **Header:** a compact green header with today's hasanat (Hasanat icon), the line "at the least — Allah multiplies as He wills", and Noor (lantern icon).
  - **Today tab:**
    - a row per source: Quran (Quran icon), Duas and adhkar (new Duas icon), Hadith (new scroll icon);
    - under each row, its count and a one-line basis, such as "10 per letter · Tirmidhi 2910" or "2 stated · 29 general rule";
    - "From stated amounts" and "From the general rule" totals;
    - the latest deeds.
    
    Tapping a source opens that day's deeds for it, each with its calculation ("532 letters × 10") and its reference chip.
  - **Week tab:** seven daily bars and the all-time total.
  - **Sources tab:** every rule from `rules.json`, with its hadith wording, reference, grade, any disagreement note and a link. Below the rules, a plain note explains how letters are counted, how the reading-time minimums work, the scholars' caution about counting deeds, and that these are minimums.
- **In the readers:** when a deed counts, a small, non-blocking note appears, such as "+5,320 hasanat". A Settings switch, "Show hasanat while reading", defaults to on.
- **Icons:** draft SVGs are in `docs/superpowers/specs/2026-12-08-hasanat-icons/` (`duas.svg`, `hadith.svg`, `hasanat.svg`, `noor.svg`). They move to `assets/icons/` and are shown with flutter_svg.
  - The bottom bar's Duas tab uses `duas.svg`, and the Hadith tab uses `hadith.svg`. Both keep the bar's existing 32 dp size and 1.0/0.4 opacity.
  - Places where `ic_quran.png` stands for Hadith also switch to the scroll: the Hadith picker banner and Home's Hadith quick action.
  - The builder may refine the drawings, keeping their look: emerald gradient, gold rim, gloss, no faces.

## Left to the builder

- **Code:** the Riverpod structure, file layout, and Hive adapters or maps.
- **Recording:** how each reader reports deeds. Use one `DeedRecorder` or similar entry point, so the three readers don't each write to Hive.
- **Layout:** exact styling and copy, following the app's existing screens.
- **Note design:** the style of the "+hasanat" note.
- **Tests:**
  - the rules engine;
  - page-letter sanity;
  - reading-time gates under a fake clock;
  - day boundaries;
  - recalculation;
  - widget tests for the Hasanat page tabs.
