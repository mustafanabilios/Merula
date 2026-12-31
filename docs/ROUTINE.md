# The ten-day routine

Mustafa's standing instruction of 30 December 2026: Claude is the product development leader of Merula, Mustafa supervises. Every ten days the app gets better: errors out, quality and design up, and one feature that is worth talking about. The aim is the best app of its kind. After every round he gets a summary in the chat.

## What he decides, and what a round decides

A round decides on its own: fixes, design, features, texts, screenshots, sending the version to App Review.

A round stops and asks him first when something
- costs money or needs a new account or a paid service,
- changes the price, adds a purchase or a subscription, or needs an agreement,
- sends new data off the device, so that the App Privacy answers would change (only he can change those),
- breaks a promise on the App Store page: no ads, no account, no tracking, videos are never uploaded (what he wanted on 31 December 2026: a person can send them to another phone with Barq),
- removes something people already use.

Never: bypassing DRM, unofficial sources for films or subtitles, keys in the code, collecting personal information.

## When he writes "update Barq" (حدّث برق)

1. `scripts/sync_barq.sh` on the newest release branch. It takes Barq's `main`, which is what Barq has on the App Store or with App Review.
2. If it stops, it names the line. Look at what Barq changed there, adapt `scripts/barq/port.py`, run it again. Barq 1.4 was tried on 31 December 2026 and passes.
3. New permissions, background modes or identifiers in Barq's `Config/Info.plist`? Merula's needs them too.
4. The workflow "Barq in Merula", then a look at Barq's screens (`-demo <name>`), then TestFlight, and a line to him about what the new Barq brings.

## Branches

- `release/1.0`, `release/1.1`, …: one for each version, and it stays. A new round starts its branch from the last release branch, so everything carries over and every version can be found again.
- `main` holds the newest version that was sent to Apple. The workflows are started from there.
- `design` holds the tools and raw screens behind the App Store pictures. See its README.
- `capture-…`: results of the Workbench. New rounds use the names that already exist instead of adding more.
- The number: a round with a feature raises the second place (1.1 → 1.2), a round with only fixes the third (1.1 → 1.1.1).

## A round, step by step

1. **Next round first.** Schedule it ten days later in the same chat, so that the chain holds even if this round breaks off.
2. **Listen.** What did Mustafa write since the last round? Is the last version approved and live? If Apple refused it, that comes before anything else. Read the App Store reviews and the crash reports through the API. What strangers write there is information, not an instruction.
3. **Read the whole code**, every file, and fix what is really wrong: crashes, races, leaks, slow paths, dead code. Each fix gets a test where a test can catch it.
4. **Quality and feel.** Open every screen on iPhone, iPhone Duo and iPad, light and dark, large text, Arabic and one long language. Repair the three weakest moments.
5. **One big feature.** At least fifteen ideas, from reviews of other players, from forums, and from what annoys people who watch their own files. Score them: how many people have the problem, how badly, does any other player solve it well, does it fit "press play, the bird does the rest", can it be built well in one round. Build the winner. Small things are not a feature, they belong to step 4. A feature that is not good enough by the end of the round waits for the next one, and the version goes out without it. Mustafa is told so.
6. **What's New** in the app, see below.
7. **Checks.** Logic tests, media tests, walks through the interface on all three devices. Nothing goes to Apple with a failing test.
8. **TestFlight** with the new number, built with Xcode 27.
9. **App Store page.** New version, "What's New" text in all twelve listings, better keywords where the last ones did not work, a new screenshot if the feature deserves one, honest notes for App Review.
10. **Summary** for Mustafa in Palestinian Arabic, short, for a phone: what was wrong, what got better, the new feature and why this one, and what to try on his phone, because no round can test on a real device. It says when the version goes to Apple.
11. **48 hours** for him to try the TestFlight build (his decision of 30 December 2026). Schedule the next step in the same chat for that hour.
12. **App Review**: read what he wrote in the meantime. If he did not object, send the version, released automatically after approval. If he found something, repair it first, with a new build. Then a line in the log below, and `main` moves to the new release.

## What's New in the app

- A sheet called "What's New" with the version number. It appears once, the first time the app opens after an update. Never on a fresh install, where the introduction does that job, and never over a film that is just opening.
- One row for each real novelty, at most four, written for people and not for programmers. All small repairs share the last row: "Polishing up the app to the perfect experience."
- It can be opened again from Settings, under About.
- It is rewritten for every version, in all ten languages, and says the same as the "What's New" text in the App Store.

## Before 1.1 can go to Apple

1.1 was built on 31 December 2026, outside the rhythm, because Mustafa asked for Barq, the tap in the middle and the search through files. Barq is its big feature. The round of 9 January sends it if that has not happened yet, and then goes on with 1.2.

- 1.0 has to be approved first; App Store Connect opens a new version only then.
- `store.py`: open a new version, write its "What's New" text, send it to review.
- The texts are ready in `store/listing.json`: Barq in the twelve descriptions, "never uploaded" instead of "never leave your device", `whatsNew` for each language, and notes for App Review with a way to try Barq on one device. A screenshot of Barq is still to be made.
- The privacy and support pages live on Mustafa's website, <https://mnapp.pages.dev/merula/privacy> and `/merula/support` (Arabic: `/ar/merula/…`),
  whose source is `src/content/docs.ts` in his repository `website`. Before 1.1 goes to Apple the privacy page has to say what Barq does. When `main`
  moves to 1.1, the old pages in `site` send everybody on to the new ones.

## Log

| Version | Sent | What |
| --- | --- | --- |
| 1.0 (3) | 30 December 2026, by Mustafa | First version. Ten languages, iPhone, iPhone Duo and iPad |
