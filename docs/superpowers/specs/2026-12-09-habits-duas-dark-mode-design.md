# Habits, evening duas, harakat and dark mode: design

Date: 2026-12-09 · Target release: v1.7.0

## Why

- **Habits** is part 2 of the Hasanat feature (`2026-12-08-hasanat-tracking-design.md`). Part 1 counts deeds. Part 2 gives a reason to come back every day: a small minimum that keeps a streak, and a bigger goal for doing more.
- **Evening duas:** four evening adhkar show the morning Arabic with a note saying "say أمسينا instead". The user wants each evening dua in its own words.
- **Harakat:** some Arabic in the app has no diacritics: text written by hand during the dua cleanup, the two existing evening versions, and phrases such as صلى الله عليه وسلم inside otherwise vowelled duas. All of it must be vowelled like the rest of the book.
- **Dark mode:** a Settings choice between System, Light and Dark.

All four ship together as v1.7.0.

## Goals

### Habits

- **The minimum** keeps the streak. It is a checklist of deeds, and every item must be done on the day.
  - Default: 1 Quran page, and the morning **or** evening adhkar.
  - In Settings › Hasanat the user chooses the items and how many:
    - Quran pages: 0–20 (default 1);
    - morning or evening adhkar: on/off (default on);
    - after-prayer adhkar, as a number of prayers: 0–5 (default 0);
    - hadith: 0–20 (default 0).
  - At least one item must stay on.
  - What counts:
    - a Quran page is a `quranPage` deed;
    - an adhkar set is an `adhkarSet` deed with ref `morning`/`evening`, or `after-<prayer>`;
    - a hadith is a `hadith` deed.
  - How deeds count:
    - Quran pages and hadith count every recorded reading, re-reads included, as they do for hasanat.
    - After-prayer sets count per distinct prayer (two `after-dhuhr` deeds on one day count once).
  - A deed counts on the local date it was recorded. Finishing the evening adhkar at 00:30 counts for the new day, as its hasanat already do. *(My call.)*
- **The ring** is today's hasanat against a goal.
  - Default 10,000. Choices: 5,000, 10,000, 25,000, 50,000.
  - It can pass full. From 2× it shows "Goal ×2", "×3" and so on.
- **The streak** is the number of days in a row on which the minimum was met, counting back from yesterday. Today joins it once its minimum is met.
  - A day is the local date, the same boundary as today's hasanat (`Deed.day`, `currentDayProvider`).
  - The streak is worked out from the saved deed history, so days since v1.5.0 count.
  - It is recalculated from the current goal settings. Changing the minimum re-judges past days. This is accepted: it keeps one source of truth.
- **The weekly freeze:**
  - One per week, Monday to Sunday. It is free and does not carry over.
  - The first missed day of a week is covered automatically and shows ❄.
  - A second missed day in the same week ends the streak.
  - Today is never a missed day until it is over.
  - Days before the first recorded deed are neutral: they are not missed, use no freeze, and show · in the week row. A new user starts with the freeze ready. *(My call.)*
  - A frozen day keeps the streak going but does not add to its count. *(My call.)*
  - In the week row, a past day with some deeds but the minimum not met shows ◐. A day with none shows ○. *(My call.)*
- **Where it shows:**
  - The Hasanat page gets a Habits card at the top of the Today tab:
    - the ring with "7,450 / 10,000";
    - the streak, as an eight-pointed star with "12-day streak", and "Freeze ready" or "Freeze used";
    - the checklist with ✓ and ○;
    - a Monday-to-Sunday row of this week: met ●, frozen ❄, partly done ◐, missed ○, future ·.
  - Home's compact hasanat tile adds the streak: "7,450" in gold, then a subtitle "✦ 12-day streak" once the streak is 1 or more.
- **Evening reminder:**
  - A notification at a time the user sets (default 20:00) if the minimum is not met by then.
  - Off by default, in Settings › Notifications.
  - **The body** is fixed and carries no numbers, because it is scheduled days ahead: "Today's minimum isn't done yet. A page or a dua keeps your streak going." *(My call.)* Stale counts would be dishonest.
  - **Scheduling:** it is planned like the other alerts for the next 7 days.
    - It works without a city, at the phone's local time.
    - It counts inside the 50-alert budget, and is planned before the prayer alerts. It is off by default, so the prayer horizon only shrinks for people who turn it on. *(My call.)*
  - **When the minimum is met:** the sync checks today's minimum when it runs, and skips today's reminder once the minimum is met. Recording a deed that completes the minimum triggers a sync.
- **Copy:** never shaming. Nothing compares with anyone.
  - After a real break (a streak existed and ended), the card says "Start again today".
  - With no streak yet, it says "Start your streak today". *(My call.)*

### Evening duas

- 77, 80, 81 and 90 get full evening versions in place of the note (`evening_overrides.json` mode `note` → hand-written `replace` entries):
  - 77e: أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ… with "this night" (هَذِهِ اللَّيْلَةِ) and its English.
  - 80e: أَمْسَيْتُ.
  - 81e: أَمْسَى.
  - 90e: أَمْسَيْنَا.
  - Each has its English and transliteration.
- 78e and 89e are rewritten fully vowelled. Their English and transliteration are checked against the new text.
- **The Arabic** follows Hisnul Muslim's printed evening wording.
  - The source's evening notes are often only the opening ("اللَّهم إني أمسيت..."). The rest is the morning text with the book's own substitutions: أصبح → أمسى, this day → this night (هذا اليوم → هذه الليلة, with its pronouns), and النشور → المصير where the book has it.
- **Checking:** like v1.6.0's dua cuts, every hand-written or re-vowelled Arabic text is listed in a generated review document (book text, new text, English and transliteration). An independent reviewer checks it before release, and the user can read it too. *(My call.)*
- An id that changes in the evening set (77 → 77e and so on) only affects today's evening progress, which resets each session. Favourites keep the morning id. Deeds for `d77` still price the same.

### Harakat

- Every word of three or more Arabic letters in every dua's Arabic carries at least one haraka.
  - Exception: the Quranic disjoined letters (﴿الم﴾).
  - This is enforced by a test over the built asset.
- To fix:
  - 265, hand-written;
  - 78e and 89e;
  - صلى الله عليه وسلم → صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ (about 20 duas);
  - بسم الله الرحمن الرحيم → بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ (70, 76, 99);
  - رضي الله عنه → رَضِيَ اللَّهُ عَنْهُ;
  - the rest of 266.
- Fixes are applied in `tool/duas` (a phrase-replacement step, plus hand-written entries) and rebuilt with `dart run tool/build_duas.dart`. The built asset is never edited by hand.

### Dark mode

- **Settings › Appearance › Theme:** System (default), Light, Dark. It is saved in SharedPreferences and applied with `MaterialApp.themeMode`.
- **The palette:** a light and a dark set of named colours, as a `ThemeExtension`:
  - background;
  - card;
  - ink (main text);
  - muted ink;
  - divider;
  - emerald;
  - gold;
  - the mushaf page.
- **Moving the colours:** about 240 hard-coded colours in 38 files move to the palette or the colour scheme. Colours that stay the same in both modes stay as they are:
  - the emerald banner backgrounds (`home_bg.svg`);
  - the gold accents;
  - white text on emerald.
- **Quran pages:** `ayahStyle` colour and `pageBackgroundColor` come from the palette. That gives light ink on a near-black warm page.
- **Icons:** black PNG icons such as `ic_settings.png` and `ic_bookmark.png` are tinted with the ink colour in dark mode.
- **Contrast:** text keeps readable contrast on its surface in both modes. The light theme looks the same as today.

## Non-goals

- Part 3: the shop, profile, badges, and buying freezes with Noor.
- Weekly or monthly goals.
- Recording anything new. Habits only reads existing deeds.
- A theme schedule, an AMOLED black option or custom accent colours.

## Anti-goals

- Shaming, pressure copy, or comparison with others.
- A streak or goal that rewards swiping. It uses only deeds that passed the reading gate.
- Any reward number not backed by the rules.
- Dark mode that breaks the light theme's look, or leaves unreadable text on any screen.
- Arabic text changed in meaning while adding harakat.

## Constraints

- The stack and files as in v1.6.0. CRLF files stay CRLF.
- Notification budget: there are 50 pending alerts. The reminder takes up to 7.
- The release flow: PR, CHANGELOG, version bump to `1.7.0+10700`, then tag.

## Approaches

- **Habits:** derived from the deed history on every read (chosen), against storing a daily "met" flag. History is already the source of truth. A stored flag would go stale when the rules or the goal change.
- **Dark mode:** a palette in the theme (chosen), against per-widget brightness checks. With checks, every new screen must remember to handle dark mode.
- **Duas:** hand-written vowelled Arabic through the build tool, with a harakat test (chosen), against machine diacritisation. Machine harakat can change the meaning.

## Left to the builder

- Widget structure, file names and the ring painter.
- The exact dark palette values, within the contrast goal.
- How the phrase replacements are expressed in `tool/duas`.
