# Changelog

## Unreleased — 2026-11-18

- **Slash commands for the chat tools.** Type `/` in the launcher or a
  chat: `/plate`, `/calendar`, `/slack`, `/mail`, `/float` and `/memory
  <words>` run the read at once; `/todo`, `/event`, `/move`, `/cancel` and
  `/draft` hand the line to the model with that exact tool, and writes still
  wait for your Return. In root search the commands list above your saved
  prompts, Tab completes, Return runs. Unknown forms are refused locally.
- **Slack, work mail and Float in chat.** Say "any slack messages for me",
  "draft a slack to Pat: …", "what's new in my work inbox" or "who is off on
  friday". Slack reads (unreads, channels, threads, search), work-mail reads
  (inbox, search, one message) and Float reads (people, projects, time off)
  come back as answers. "Draft a slack to …" proposes a message that Return
  or Draft to Slack saves as a draft in Slack, owned by you; nothing here ever
  posts or sends.
- **Slack, work mail and Float in chat.** Say "any slack messages for me",
  "draft a slack to Pat: …", "what's new in my work inbox" or "who is off on
  friday". Slack reads (unreads, channels, threads, search), work-mail reads
  (inbox, search, one message) and Float reads (people, projects, time off)
  come back as answers. "Draft a slack to …" proposes a message that Return
  or Draft to Slack saves as a draft in Slack, owned by you; nothing here
  ever posts or sends.
- **Cancel an event from chat.** "Remove the chat test hold tomorrow"
  proposes cancelling one solo event (attendees are refused, since that
  emails them); Return cancels that exact event. No undo: a cancelled event
  is gone.
- **Add to Calendar.** Say "add 10:30am training to my calendar for
  tomorrow"; the answer proposes a private hold on the work calendar
  (no attendees, nobody notified), and Return or Add to Calendar adds it.
  Past starts are refused; moving an existing event stays with
  "move to …".
- **Pick Color from Screen.** The macOS eyedropper, and the picked pixel on
  the clipboard as `#RRGGBB`. The copy is the whole action: the panel stays
  closed and no answer is shown. `Escape` writes nothing and stays closed.
  Find it with `color`, `eyedropper`, or `hex`; a hotkey can be set on the row.
- **Every Fallback Command is reachable.** Each one after the first has a row
  at the foot of root search; before, only the first could run.
- **Empty Trash asks for a second Return.** A global hotkey on it still runs
  at once.
- **Hotkeys on house commands and on snippets with an argument** work before
  the launcher has been opened and show the panel when they need text.
- **`{cursor}` in a snippet places the caret.** A Quicklink slot can be
  written `{query}`, `{{input}}` or `{argument name="…"}`.
- **Command actions** take quoted arguments, run in the home folder and stop
  after five minutes.
- **Forget Learned Ranking** for one row in `Command+K`, and **Export All
  Chats** in the AI Chat rail.
- The clipboard blob and agent session folders are owner-only.
- **Calendar rows have numbers.** An agenda answer is a worklist like the
  plate: "2 move to 16:00" proposes that event's move, and an event that has
  ended says "over".
- **The plate answers at once the second time.** A read from the last five
  minutes is reused and says when it was read; "refresh my plate" or any
  change made here reads it again.
- **"What's on my plate" always reads the plate**, not memory's older task
  list, and the plate's Clean up now shows tasks done elsewhere (a newer
  version, a sent mail or Slack message, a merged PR, today's event over).
- **The clock follows you.** Away from China the model also gets your local
  time; the calendar stays in China Standard Time.
- **A slow write says so.** Outlook once took over 15 s and moved the event
  while the app reported a failure; writes now get 40 s, and a timeout says
  the change may have gone through.
- **`make eval`**: the routing evals now live in the repo, on made-up data
  (routing 35/36, follow-ups 11/12, layout, clock, calendar rows and a bare
  number all pass). The event move was run once on the real calendar
  (`LiveCalendarMoveTests`): moved, read back, undone.
- **The chat knows the time.** The prompt carries today's date, and every
  calendar and plate result starts with the current minute. "When is my next
  meeting" at 13:43 used to name the 12:00 meeting (0 of 5 runs on
  deepseek-flash); now it names 15:00 (5 of 5).

## 2026-11-17

- **The plate reads as a list again.** Each section is a heading with its rows
  one per line, and a numbered list keeps its own numbers (row 3 used to show
  as 1, or ran into the line above). "+N more" no longer drops a section's
  uncounted extras. deepseek-flash kept the layout in 4 of 4 runs.
- **The plate is a worklist.** Its rows are numbered; type `3` for next steps
  on row 3, `3 done` or `3 friday` to change it, `3 open` to open its link.
  Tested on deepseek-flash: 28 of 28 numbers kept, every row command reached
  the right tool, and a bare number answers at once.
- **Change what is already there.** "push the backup check to friday", "mark it
  done" and "move run club to 18:00" propose the exact task or event, old →
  new; Return makes the change and ⌘Z on an empty field undoes it. Repeating
  tasks and events with attendees are refused. A command ("move … today")
  no longer runs a web search first.
- **Read with the keyboard.** Space on an empty field pages a long answer
  down (⇧Space up); the Latest chip shows ⌘↓.
- **New chat tools.** `read_url` reads a link. `open_work_item` opens a project
  folder, a stage folder, or its current document under `~/Documents/Work`
  ("open the latest jade fox discussion guide"). `show_plate` reads the plate,
  `read_calendar` the work calendar, and `propose_todoist_task` shows a task
  under the answer that **Add to Todoist** adds, or Return on an empty field
  (the footer reads **Add to Todoist ↩**; ⌘↩ still pastes). That is the only write.
  New switches: Work files and Calendar.
- **Long answers read from the start.** Quick AI grows with a long answer, up
  to 760 pt for that chat, then keeps the question at the top with **Latest**
  instead of racing to the end. A first question in a new chat is held too. A
  slow tool's waiting line counts its seconds.
- **Answer receipts refresh.** The answer detail no longer stays on
  "Streaming" and "No route recorded" after the answer has finished.
- **Translator `Command+K`.** Actions and Translation History: the newest 50,
  searchable in both languages, reopened without a model call. The history was
  saved before but never shown.
- **Settings › General › Features.** One card of on/off switches. Type to Click
  is now off by default.

## Unreleased — 2026-10-30

- **DeepSeek leads web search.** Automatic now tries DeepSeek's search API
  (`/v1/tools/search`, the DeepSeek provider key, else `DEEPSEEK_API_KEY` in
  `~/.config/secrets.env`) first, then Bocha for a Chinese query, then Tavily,
  then Brave. DeepSeek is also its own choice in Models › Web search. In a
  timed run of 10 real queries each it answered in 0.47 s (median) against
  1.5 s for Brave and 2.8 s for Tavily. Queries over 128 characters are cut
  to the API's limit.

- **Paste works in every field.** While the launcher, Settings or the
  Translator is key there is no Edit menu, so ⌘V, ⌘Z and ⇧⌘Z did nothing in
  a Quicklink, snippet or settings field. Each of these windows now sends
  Cut, Copy, Paste, Select All, Undo and Redo to the focused field itself
  when nothing else claimed the key; the Quick AI composer's image paste
  still comes first.

- **A copied image is no longer attached when Quick Launch opens.** Opening
  the launcher used to attach any image copied since the last open, so a
  screenshot copied for somewhere else rode the next question. That is now
  General › Launcher Behaviour › Attach a copied image when Quick Launch
  opens, off by default. Paste (⌘V), the capture keys and double-tap right ⌘
  attach on request as before, and every chip keeps its ×.

- **Double-tap right ⌘ no longer fires by accident.** Two quick right-⌘
  shortcuts whose key the system took (⌘Tab, ⌘Space) or that ran under
  Secure Keyboard Entry looked like a double tap and attached a window
  screenshot. A click or an app switch between taps now cancels it, only
  the right ⌘ key itself counts, and nothing fires while secure input is on.

## Unreleased — 2026-10-20

- **Vault Search and the House server are removed.** The vault and its server
  are retired, so the `search_vault` tool, the Vault Search catalog,
  the stock Vault researcher assistant and every `ssh` lane are gone. Chat
  tools are now Memory, Tasks, Skills and Web search. Pages are read with a
  direct fetch only. Web search calls Tavily, then Brave when Tavily fails or
  has no key; Bocha still leads a Chinese query when that key is set, and Exa
  stays an explicit choice. Tavily and Brave fall back to the keys in
  `~/.config/secrets.env` when Keychain has none. The Google, Bing, DuckDuckGo
  and News providers are gone; a saved choice of one falls back to Automatic. A
  saved assistant or chat that names the Vault tool drops it on load. Open Source
  now opens files from the memory repo, the skills repo and the Work folder.

## Unreleased — 2026-10-17

- **Read Aloud is removed.** The Read Aloud and Stop Reading commands, the
  answer's Read aloud action and its `⌘L` key are gone, along with the client
  for the Local TTS service, which is retired. Saved settings that name them
  (a rebound key, a Fallback Commands row, an alias, a hotkey or a pin) drop
  those entries on load; every other setting still applies.

- **Type "good morning in japanese" to translate from the launcher.** Root
  search reads `<text> in <language>` (or `into`) the way Raycast's
  Translator does. A row shows the live translation from the chosen model.
  Return copies it, ⌘↩ pastes it, and Return before it arrives opens the
  Translator on the text and language. A full language name puts the row on
  top. A prefix ("in jap") puts it just under Ask AI. A local answer such as
  `5 km in miles` still wins.

- **The Translator lets you choose the source language.** A "from" chip (⌘F)
  offers Auto detect or a fixed language beside the "to" chip (⌘T), with a
  Swap button between them. A fixed source is named in the request, and the
  choice is remembered. Picking the same language on both sides flips the
  pair. The footer drops its Target hint because the chips show their keys.

- **The Emoji & Symbols catalog is back.** It was removed earlier in this
  release and is restored as it was: the 9-column grid with Frequently Used
  first, search by name or plain word, Return pastes and ⌘↩ copies, and the
  skin tone setting in Settings › Clipboard & Capture. Saved skin tone, pins,
  aliases, and hotkeys for emoji load again. New: ⌘⇧C copies the code points
  (`U+1F525`), as in Raycast's Copy Unicode.

- **Three features are removed.** The color picker (Pick Color from Screen,
  the Colors catalog and its settings), the clarifying-questions card (the
  `ask_user_question` tool and its setting) and the Welcome overlay are gone.
  Old settings keys for them are ignored on load, and saved Color item
  records are dropped. Saved chats that carry a question card load without
  it. Files the features left on disk, such as `color-history.json`, are not
  deleted.

- **The Chief of Staff face is retired.** House captures, makes recallable
  and assists in the moment; synthesis and judging happen downstream. AI Chat
  loses the pinned conversation, the waiting cards, Discuss branches, the
  `cos` CLI calls, the notices and every key that only worked there. AI Chat
  is a plain chat window again. An old pinned conversation in history is
  dropped on load; its file on disk is left alone.

## Unreleased — 2026-10-16

- **House packages are pinned by tag.** `house-chat-core` and the new
  `design-system` package (`HouseDesign` tokens) are `.package(url:, from:)`
  dependencies, so a fresh clone builds with no sibling folders. The copied
  `HouseDesign.swift` is gone. `scripts/stamp-package-pins.py` replaces the
  source-fingerprint stamp and records the pinned versions in Info.plist.

- **HouseChatCore is its own repo.** The shared chat core moved out of
  `Packages/HouseChatCore` to `../house-chat-core`, with its history. Quick
  Launch and RTI now depend on it by sibling path, so neither needs the
  other's working tree. `make test` runs its suite from there, and the
  build provenance stamp lives with it.

## 1.6.0 — 2026-10-15

- **Clipboard History is an Add Context source.** `⇧⌘A` (or `@`) now lists
  Clipboard History beside Files… and Link…. Text attaches as a labelled,
  Clipboard source; images and copied files attach as typed chips. Attaching
  never sends and never touches the draft, and only what the clipboard
  catalog already kept can be chosen (concealed and transient copies stay
  dropped, and nothing new is captured).
- **Saved transforms take named arguments.** A prompt may ask
  `{argument name="audience" default="Editorial" options="Editorial,Casual"}`
  and `{clipboard}`. A slot with options opens the keyboard-first Transform
  chooser once per slot; a required text slot asks for a value before sending,
  and a slot with a default fills silently. `{selection}`
  and the appended-source behaviour are unchanged, and the clipboard is read
  only when the prompt explicitly asks for it, on the user's action.
- **Review Changes.** A saved action can be set to Review before replacing.
  The original and the proposal are shown together with Copy, Cancel and
  Accept, and Accept writes back through the same fail-closed live-selection
  check as Replace Selection. The target is bound to the actual source before
  the request starts; an attached source or changed selection copies instead.
  Closing the panel, cancelling, or starting a new chat drops pending reviews
  and argument forms.
- **Text-only transforms.** A plain saved action can be marked text only: it
  offers the model no tools and skips web search and page reading. Assistant
  and ordinary-prompt behaviour is unchanged. Source text remains literal,
  even when it contains placeholder-shaped braces.
- **Formatted response paste.** Paste Formatted Response (`⌃⌘V`) preserves
  supported text formatting without carrying the app's dark/light ink. Plain
  text remains the default and fallback; delivery writes transient markers.
- **Direct Quick AI hotkey.** An optional global shortcut opens the composer
  with pre-focus context and never submits automatically. It is off by default
  and reports conflicts before registration.
- **Clipboard controls.** Added observed-app metadata and exclusions, source
  tags and filters, optional age retention, OCR settings, QR/text extraction,
  plain-text paste, rename, Open, Save as File, and typed Attach to Question.
  Existing pins, payload budgets and privacy markers remain enforced.
- **Screenshot browser.** Added multiple folders, list/grid layout, image/video
  browsing, OCR modes, explicit capture saving and a Preview annotation-copy
  action. Videos use Open/Reveal rather than image delivery. File operations
  avoid unavailable cloud placeholders; annotation copies leave originals alone.

## Unreleased — 2026-10-03 (free DMG release)

- **`make dmg` packages a free download.** It builds with ad hoc signing, wraps the app and an Applications link in `QuickLaunch-<version>-macos-arm64.dmg`, and writes `SHA256SUMS`, `RELEASE_NOTES.md` and the draft-release command. `scripts/verify-dmg.sh` mounts the image read-only and checks the layout, the strict signature, the architecture, the version and the bundled notices without launching the app. No Developer ID is needed. The notarized `release.sh` path is unchanged.
- **Nested code is signed first.** `build-app.sh` signs any nested framework, helper or XPC service deepest first, before the app. Today there is none.
- The README Install section starts with Download and explains the first open of an app that is not notarized.

## Unreleased — 2026-09-26 (House sweep, second pass)

- **Screen History is retired.** Quick Launch's own collector, its search
  catalog (owned store and the closed Coast database), the Screen History
  Settings tab, Save to Vault, the import review, the maintenance command and
  the menu-bar capture status are removed. `screenctx` (memory-screenctx) is
  the House's one screen-history collector. Capture was never on, the owned
  store was empty and the Coast database is gone from this Mac. Settings keep
  loading: a saved launcher item of the retired kind is dropped on its own
  instead of resetting every setting. Settings tabs after Clipboard move up
  one (`⌘5` AI Commands, `⌘6` About, `⌘7` Keyboard Shortcuts). The old files
  in Application Support are left in place and no longer read.
- **Capture to Memory calls `recall capture`.** `remember` stays a hidden
  alias in recall, so nothing breaks.
- **A cancelled web search stops.** The Automatic chain no longer tries every
  later backend after an Escape.
- **A cancelled command ends at once.** Cancelling a `cos`, `recall` or other
  command call no longer waits for a background job that still holds its
  output, and a call cancelled before it starts runs nothing.

## Unreleased — 2026-09-24 (Chief of Staff memory design)

- **Learnings are rows.** The Charter view lists them from `cos learnings`
  (text, where it applies, who taught it, how long ago), each with Forget
  (`⌘⌫` when focused) → `cos forget`. The charter keeps only the policy.
- **Add rule has a scope:** Everywhere, This project, or This sender (the
  project and sender of the card or filter it was opened on) → `cos rule
  --scope`.
- **Activity shows today's model calls** against their caps, and when the
  breaker holds them.
- **A card a crash cut off** says "Did not finish; check before retrying."
  and has no Do it (Edit, Later and No stay). A card whose actions run now
  says so and runs nothing more. A learnings card shows two rules that
  disagree, each with Forget (1, 2).

## Unreleased — 2026-09-23 (Chief of Staff contract v1)

- **The Chief of Staff learns, runs by consent, and shows its work.** Every
  card has quiet More and Less (`⌘=` `⌘-`; Less asks an optional why). After
  a Do it on a card whose actions are all status notes, tasks or task closes,
  and not DECIDE, the conversation offers "Always do this for <project>?"
  (`⌘Y`, esc). Done and auto cards have Undo (`⌘Z`); what a rung ran shows
  under FYI as "I did this", the reviewer's reason on hover. An escalated
  card shows the reviewer's line; a card still waiting on the reviewer is
  hidden. Morning and meeting cards have their own styles.
- **Three pages beside List and Board:** Activity (`⌥⌘3`, the day's read,
  proposed, reviewed, ran, closed, failed and your answers; `⌥⌘[` `⌥⌘]` move
  a day), Artifacts (`⌥⌘4`, Prepare's drafts; Return opens one in its default
  app, only when asked), and Charter (`⌥⌘5`, read only, `⌘N` Add rule, `⌘O`
  Edit charter, the Always do rungs with Remove `⌘⌫`).
- **Discuss (`⌘D`)** on a card or a draft opens a new ordinary AI Chat,
  titled with the headline, the card's text and its source files (under
  the local vault clone only) on the attachment tray. The pinned thread stays clean.
- Notifications: a card a rung ran never notifies; a meeting card is an
  active banner ten minutes before it starts; the morning brief is quiet.
- Every verb is the `cos` CLI (`more`, `less`, `always`, `never`, `undo`,
  `rule`; reads `activity`, `artifacts`, `charter`, `rungs`). All of it acts
  only inside the pinned conversation.

## Unreleased — 2026-09-23 (Chief of Staff)

- **Quick Launch is the Chief of Staff's face.** AI Chat pins a Chief of
  Staff conversation at the top of its chat list (never renamed or deleted,
  with its waiting count; it takes no `⌘` number, so every chat keeps its
  own), and `⌘K` › **Chief of Staff** and the launcher row (`cos`) open it.
  Everything is additive: Quick AI and every other chat keep their provider,
  tools, keys and palette order (regression tests prove it).

  Cards are not equal. The header's status line carries health (a red dot
  and "6 jobs failing"; `⌘I` shows which). Then DECIDE (the largest cards:
  headline, why, due as "by tomorrow", actions; three until Show all), TODAY
  (compact rows, `⇧⌘↩` twice runs them all), WAITING ON OTHERS, PROJECTS
  (`cos projects`: risk dot, phase, next date, open and waiting counts; a
  click filters), LATER (when each returns), FYI, then the decided history
  and the chat. `⌥⌘1` List, `⌥⌘2` Board (Decide, Today, Waiting, Later, Done
  this week; `⇧⌘T` adds the filtered project's task lanes), `⇧⌘P` project
  filter, `⌘N` New task (`cos add`). These keys act only inside the pinned
  conversation, and show as key caps along its foot; `⌘1` to `⌘9` stay the
  rail's everywhere.

  Keyboard first on a card: `↑` from an empty composer or `⌥↑` onto the
  cards, `↑↓` (and `←→` on the Board) between them; `⌘↩` Do it (Got it when
  nothing runs), `⌘E` Edit (`⌘↩` Run, `esc` Cancel), `⌘L` Later (Tonight,
  Tomorrow 9:00, Next week, Pick date), `⌘⌫` No, `⌘R` Bring back, `esc` back
  to the composer. Every verb is the `cos` CLI; Quick Launch never writes
  the thread.

  A question in the conversation runs on the normal pipeline (DeepSeek Flash
  when offered, the read-only tools, attachments) with the Chief of Staff's
  instruction, the waiting cards and the last twelve proposals as its system
  message. Both turns go to the thread through `cos append`.

  Quick Launch sends the Chief of Staff's notifications: DECIDE is time
  sensitive with Do it, No, Open and Reply; TODAY and FYI go to Notification
  Centre only, grouped by project, one summary for three or more; WAITING
  never notifies; health only when a new job turns red; none from 23:00 to
  07:00. A Reply starting with `task:` adds a task on the card's project.
  It touches `app.alive` every 30 seconds, so `cos` leaves its own banners
  alone.

  The AI Chat root view no longer forces a minimum width; a narrow window
  reflows.

## Unreleased — 2026-09-21 (Bocha and Exa)

- **Bocha and Exa join the search backends.** Bocha is the Chinese-web lane
  and Exa is semantic discovery; both are called directly with a Keychain key,
  like Tavily and Brave, and both appear in the same picker.

  **Automatic** now prefers Bocha when the query contains Chinese characters
  and a Bocha key is stored, then falls back to Tavily, the self-hosted
  search service, and Brave. Detection is by CJK ideographs only: kana or Hangul
  alone do not trigger it, so a Japanese or Korean query keeps the English
  order. Exa stays an explicit choice rather than a fallback step.

## Unreleased — 2026-09-21 (searchable web backends)

- **The web-search provider is now a real choice, not four names for one
  service.** Automatic / Google / Bing were all the self-hosted search service on
  the House server, only with a different engine set. The picker in **Settings ›
  Models › Web search** and `⌘K` › **Search providers** now offers Google,
  Bing, DuckDuckGo, and News through that stack, plus **Tavily** and **Brave**
  called directly from the app with a Keychain key.

  **Automatic** is the Pi lane order: Tavily when a Tavily key is stored, then
  the self-hosted search service, then Brave when a Brave key is stored. A backend is
  skipped when its key is missing and fallen through when it throws or returns
  nothing, so an outage of that service no longer loses the answer to a dead free
  stack. Explicit Tavily or Brave without a key says so instead of failing
  quietly.

  The two keys sit in the same owner-only Keychain as provider keys, under
  stable feature names rather than a fabricated provider UUID. They are never
  written to settings, logs, or the repository. Tavily and Brave send the query
  to that provider; the self-hosted service stays on the private VPS.

## Unreleased — 2026-09-20 (the `/` palette)

- **Typing `/` in the composer now opens the command list.** The placeholder
  has read "Ask anything, @ to attach, or / for commands…" since v1.4, and
  typing `/` opened nothing. The `@` half had a trigger and a menu; `/` had
  neither, and the fuzzy matcher that would have driven it was drawn in one
  place only, the launcher's root search, which never renders on a chat
  surface.

  Nothing about the commands themselves changed. `/new` and `/clear` were
  already routed, and every saved-prompt alias on the `/` prefix has expanded
  through `SavedPromptResolver` on both surfaces for as long as the prefix has
  been `/`. They were simply unnamed anywhere in the app: no menu, no palette
  row, no settings pane, no help text. The only place either was ever printed
  was the error you got for typing a different one.

  The palette has no search field of its own, because the draft is the
  search: the `/` stays where it was typed, the rows narrow as the name is
  typed, and the composer keeps the keyboard. `↑` `↓` move, Return takes the
  highlighted row into the draft rather than sending it, which leaves room for
  an argument and keeps a destructive `/clear` two keystrokes away rather than
  one. Escape closes the list and leaves the draft alone.

- **Skills can be asked for by name.** The skills in `~/.claude/skills` were
  reachable only when the model chose to call `read_skill`. `/<skill>` now
  puts that skill's own text in front of the question, capped as it always was
  at twelve thousand characters. A built-in or a saved prompt of the same name
  still wins, a name that is not a skill folder holding a `SKILL.md` still
  reaches the unknown-command refusal, and the composer says "Runs the
  <name> skill" before Send, so that much guidance is never added silently.
  The thread records which skill ran.

## Unreleased — 2026-09-20 (later)

- **Quick Launch can now lay out its own AI Chat window.** Every window
  layout and move works on it: halves, thirds, two thirds, quarters, sixths,
  the sixths, Center, Restore, the display moves, and the Left Half cycle
  that steps half to two thirds to a third. macOS's own Move & Resize menu
  has halves and quarters but no thirds at all, and no keys on any of them,
  so this is the only way to put the chat window on the first third by
  hotkey.

  Three things were in the way, all of them assumptions that the layouts only
  ever act on the app *behind* the launcher. The target resolver skips this
  process by design. The chat window's view model was built with no window
  manager at all, so the command died at a guard before the process check
  even mattered. And the apply path hides the window first, for screen
  capture, which would have ordered the chat window out and then resized it.

  A layout picked in the launcher acts on the chat window when that window is
  the one in front; the chat's own palette always acts on it. Otherwise
  nothing changes: the app behind the launcher is still the target. The
  actuator is `NSWindow.setFrame`, not Accessibility, which is the supported
  call for an app's own window, and the geometry is the same `WindowLayout`
  and `WindowCycling` the external path uses, so the two cannot behave
  differently. The top-left coordinate conversion both paths need is now
  written once.

## Unreleased — 2026-09-20

The AI Chat window, after a deep read of where its latency and its clutter
actually came from (`docs/ai-chat-deep-dive-20260920.md`).

- **The AI Chat window had no menu bar, and now it can be tiled.** Two faults,
  one on top of the other. The menu was installed only `if NSApp.mainMenu ==
  nil`, which was never true, because the SwiftUI `App` lifecycle installs a
  bar holding the app menu alone at launch. So the chat window came up with
  no Edit menu, no View menu and no Window menu at all. And because there was
  no Window menu, `NSApp.windowsMenu` was never set either, so macOS never
  added its own window commands. Our bar replaces the SwiftUI one now, and
  the Window menu is handed to AppKit once the bar is installed, which brings
  Fill, Center, Move & Resize (halves, quarters, arrange, return to previous
  size), Full Screen Tile, Move to Display and the window list. The window
  itself was always an ordinary titled, resizable window; it simply never
  told the system it had a Window menu to put them in.
- **A long chat no longer slows down while an answer streams.** All three
  markdown caches failed at once. The segment cache held a single entry, so a
  thread of several answers missed on every one of them and re-parsed each
  answer on every body pass. The render and height caches held 24 entries
  each and were keyed by the text, and a streaming answer produces new text
  about thirty times a second, so within a second they held nothing but
  snapshots of the answer in flight and every finished answer above had been
  evicted. Each miss cost a full CommonMark parse and a text layout. Answer
  text is now cached in a bounded store that keeps the answer still arriving
  in its own slot, where it cannot displace the answers above it.
- **Streaming no longer waits for the disk.** The durable checkpoint rewrites
  the whole conversation file and fsyncs it twice, and it was awaited inside
  the loop consuming the model's tokens, every 800 characters. It is started
  and not awaited now, one at a time; a checkpoint skipped while another is
  in flight costs nothing, because the next carries what it would have
  written and the archive serialises its own writes.
- **The composer scope pill is gone, and the tools are always offered.** In a
  chat with no attachment every tool was already allowed, so the only thing a
  click could do was withhold them, and because the label was chosen before
  the override was read it went on saying "Standard chat" while it did. The
  withhold itself is gone too: a grounded request was never told the tools
  existed, so the model could not judge whether it needed one. It is offered
  every enabled tool now and told, in the system prompt, that a source is
  attached and to answer from it. Attachment scoping is unchanged, so
  "summarise this file" still reads the file.
- **The composer names the destination only when it is worth naming.** "Will
  send to DeepSeek API" was on screen before every message and said nothing
  the user had not chosen. The line is drawn now only for a blocked route, an
  on-Mac route, or an image going somewhere other than the chosen model. The
  route is still recorded against every answer, and a missing API key still
  blocks before Send rather than after it.

This amends the approved plan of 17 September on two points: the visible
Attached sources / Broader search control, and the withholding of tools from
a source-grounded request. `docs/chat-harmonization-plan-20260917.md` and
`CLAUDE.md` carry the amendment.

## Unreleased — 2026-09-19

A bug hunt across the app, prompted by a review pass. Everything below is a defect that shipped, not a preference.

- **The Emoji & Symbols grid no longer crashes on the up arrow.** A filtered grid whose match count did not divide by the nine columns produced a negative selection index, and the selection announcement then read past the front of the list. The wrap is a true modulo now, and the up direction is covered by a test; the grid test previously pressed the down direction only.
- **A chat can no longer lose its earlier turns.** The decision to start a new chat was evaluated twice, once to reserve the conversation and again after a web search or page read, and the second evaluation could flip on the five-minute interval and then hand the new chat the old chat's identity. The decision is taken once and frozen. The archive merge is a union as well, so a live conversation thinner than the stored record can no longer replace it.
- **Screen History retention only spends media it can actually delete.** The storage cap counted imported Coast media it can never remove, so the cap stayed out of reach and every pass deleted further owned captures while Coast media stayed. The cap is sized against reclaimable owned bytes, and the cap path never queues a row whose file cannot be removed. The age-based path is unchanged: it still queues an unowned Coast row for metadata removal while leaving its file in place and counting it as retained.
- **A crash while writing a media segment no longer ends capture.** A stage whose manifest was written before its first frame was treated as corrupt forever, so every later capture failed until the directory was removed by hand. An empty stage is recovered now.
- **The retention review was always empty.** `previewPrune` was synchronous where the protocol requires `async throws`, so the protocol's default stub answered instead of the store and the review reported no planned rows whatever the policy said.
- **Credential-shaped JSON is redacted.** The documented `"token": "…"` form escaped redaction, because the pattern required the name to be followed directly by `:` or `=`, so a quoted JSON key such as `{"api_key":"…"}` was written into the stored conversation unchanged. Tool-call arguments and stored errors now redact the quoted and unquoted forms alike.
- **A damaged conversation record is an error, not an empty chat.** Turns, attachments, tool rounds, session links and receipt refs are required on decode, and an extraction document must carry a kind and a name. An absent or null field used to decode as an empty history, which was then persisted over the real one. A damaged record is now reported rather than rewritten.
- **Provider, Keychain and extraction failures say what went wrong.** A non-2xx response reported the status code with the provider's message discarded, a Keychain read error was indistinguishable from a missing key, a 200 with no parseable content completed the turn empty, and an artifact that no longer decoded disappeared from the prompt while the storage view still reported its role as present.
- **Escape during a Vault Search cancels it.** The search published after Escape and dropped the typed question, because the submitted input was never recorded for the enrichment restore path. A cancelled question also no longer reaches the provider.
- **Thousands separators evaluate correctly.** `1,000 + 5` returned 6 and `1,234,567` errored, because any comma between digits was read as a decimal point.
- **The AI Chat window controller is no longer retained by its own view model.** The controller-to-model-to-chat-to-controller cycle is broken, so the window and its model can be released, and the `[weak self]` captures in that initialiser can now actually see nil.
- **The Add Context record names what it could not read.** An unclosed HTML block and the pages OCR skipped are named in the note rather than silently dropped, so a partial read is no longer presented as the whole page. A Type to Click status line also carries an explicit tone now instead of one inferred by matching the controller's English prose, which is why its two error notices tone as an alert rather than as ready.
- **Smaller fixes.** Clear in Clipboard History can no longer be undone by a metadata write already queued on another queue; the attachment extraction cap matches the shared reader instead of being ten times smaller; Unix socket descriptors are close-on-exec so a spawned `python3`, `ssh` or `qlmanage` cannot inherit one; a large stale search batch waits for the in-flight build instead of folding on the main thread; the link reader reads a body in chunks instead of one byte per await; a record write and its file removal are one transaction; recent-chat pin and rename failures are logged rather than discarded; terminal archive writes are consumed, which clears the five compiler warnings that flagged them; and the hot-key registry clears its Carbon hot key when it is released.

## Unreleased — 2026-09-18

- **Snippets and Quicklinks now belong to Quick Launch.** They are stored in an owner-only local catalog instead of depending on Tuna. A surviving Tuna catalog is imported once, missing Tuna files no longer block edits, and unreadable local data is left untouched and shown as an error.
- **Clipboard History and Screenshots keep the footer on a laptop display.** The hung panel is capped to the room under the search field, and the two-pane preview block was a fixed 522 pt, so on a shorter display it pushed the footer and the last rows past the window's bottom edge. The block now shrinks to the room and the list scrolls; the preview space is unchanged where the display has it.
- **Several large screenshots no longer wedge the chat.** Two per-body-pass costs are gone: a picture chip decodes one 48 pt thumbnail per attachment instead of rebuilding an `NSImage` from the full PNG inside the body (and the chip layout asked several times per pass), and the route resolver remembers whether a provider has an API key instead of reading the Keychain on every pass. A heavy chat surface was re-evaluated a few times a second and produced hundreds of `SecItemCopyMatching` reads a second, which held the main thread at 100% CPU. The key cache is cleared when a key or a provider setting changes.

## Unreleased (2026-09-17)

- Source-first questions share one context policy with RTI. Broader retrieval needs an explicit request or scope choice; the request record states what was actually sent.
- Submitted chats, original files, normalized images, extraction and provider request snapshots are retained locally until explicit deletion. Canonical history is unlimited; the old JSON history file is a compatibility cache. Unsent attachment drafts are not archived.
- Chat models stay per-chat. The selected known image-capable model takes priority; a fallback is labelled before Send. Answers retain their effective route, tool rounds, measured timings and any provider-reported usage.
- Quick AI and AI Chat share source controls and explicit slash-command handling. `/new` cancels pending work without erasing saved chats; unknown commands stay local until Send as Text.
- Settings explains keep-all retention and confirms deletion. Corrupt owners block cleanup, and shared source copies survive while another chat references them.
- Launcher learning records only successful launches against the typed query. Hide from Quick Launch is separate from Hide Windows, with Restore and Restore All in Settings.
- Vault retrieval distinguishes no match, degraded results and backend failure. History resolves a canonical project before searching it.
- RTI consumes `HouseChatCore` and `HouseChatDocuments` from this repository. Both app build paths stamp the shared source hash before signing. Histories, settings and credentials remain separate.

## Unreleased — 2026-09-15

- **Memory and Tasks are separate chat tools.** Memory searches notes and reads today's captures. Tasks reads the due-today, overdue, and in-progress sections or, when asked, the complete open backlog across both canonical task backends. Existing installs preserve the old Memory switch's read scope when the new Tasks switch first appears.
- **`⇧⌘S` asks what to capture.** The window key no longer attaches the focused window on its own. It opens a compact capture-only chooser — Selected Text, Focused Window, Selected Area, Entire Screen — with Selected Text highlighted when the app you were in has a selection, else Focused Window; Return attaches exactly the highlighted row. `⇧⌘D` still captures the display directly, and `⇧⌘A` still opens the full Add Context menu with Files…, Link…, and Finder Selection. In the AI Chat window with no app known behind it, the chooser lists only the two screen captures and never opens with nothing to do.
- **Add Context and the Capture chooser search.** Both panes now carry their own search field, as the `⌘K` palette does. Opening one focuses it, so continued typing fuzzy-filters the rows instead of entering the composer behind them; the half-typed question is left where it was. Each pane keeps its own query, the highlight resets on every keystroke, ↑↓ and Return act on the filtered rows, a clicked row maps to its filtered position, an empty query shows a clear empty state, and Backspace edits the query rather than closing the pane. Escape closes (or, in the Link field, goes back to the rows), each query is cleared when its pane opens or closes, and the capture chooser keeps its Selected Text/Focused Window preselect while the query is empty.
- Translator waits for a pause in typing, cancels stale responses, remembers the language pair, and focuses a fresh source field on reopen. Selected-text handoffs import automatically. Swap keeps unfinished input; `⌘A` selects the native editor text.
- Quick AI and AI Chat offer Attach… in `⌘K` and through `⇧⌘A`.
- The open chat's action palette searches the current Pin Chat or Unpin Chat label. AI Chat's sidebar action menu has its own fuzzy search and keyboard selection.
- Clipboard changes refresh the list even at its history limit. Delayed pasteboard data is retried. Clipboard and screenshot catalogs keep their preview space and navigation context; reopening Screenshots refreshes saved files.
- Quick AI drafts grow to four lines, AI Chat to eight, with scrolling beyond that. Shift-Return adds a line; the primary action is clickable. Draft caret keys and pasted text retain their editing behavior.
- Attach puts files and links first, shows readiness and Retry, and offers a full selected-text preview. Selected text and pending file drops survive expansion to AI Chat. Failed attachments block a new send until resolved; regenerating an old answer preserves the new draft.
- Search Provider… in `⌘K` and the shared settings chooses Automatic, Google, or Bing for explicit and model-requested searches.
- Selected text avoids the old ambient-context cutoff. Image questions use available session OCR when vision becomes unavailable, name missing images, and release extracted text when their final owning chat is deleted.
- **Settings search, Caffeinate controls, and one registry for the in-app keys.** The Settings sidebar now searches one index of every pane and group, and the launcher offers the same rows, so a word that finds a setting in one finds it in the other and both land on the same group. The Caffeinate row and its action offer Caffeinate or Decaffeinate — only the action that changes the current state, as Pin/Unpin does — and a battery-paused session stays cancellable as Decaffeinate. The Settings card exposes the master switch, Agent Watch, the battery cutoff, and the display assertion. Settings › Keyboard Shortcuts (last tab, `⌘8`, so `⌘1`…`⌘7` still open the tabs they always did) lists every remappable in-app key — Add Context (`⇧⌘A`), the two screenshot keys (`⇧⌘S`, `⇧⌘D`), the command palette (`⌘K`), and every Quick AI and AI Chat action (`⌘N`, `⌘P`, `⌘J`, `⌥⌘K`, `⌥⌘T`, `⇧⌘M`, `⌘F`, `⌃⌘S`, and the answer keys) — records a replacement with the same hotkey recorder, and resets one or all; recording the built-in key is a reset, never a collision. An override is stored in `QuickSettings.shortcutOverrides`, normalised to the device-independent modifier bits and matched by key code, so a rebind survives a keyboard layout. The resolved table belongs to the settings it came from: the launcher panel, the AI Chat window, the footer hints, the `⌘K` rows, the key-cap tooltips, the launcher's chat-row actions, and the AI Chat menu all read the same one, so the built-in key stops working the moment a new one is recorded, on every surface at once. Replace Selection moves from `⇧⌘V` to `⌥⌘V`: `⇧⌘V` is Clipboard History's global hotkey, which won the key system-wide, and the global default is unchanged. A collision is refused and explained in both directions: a rebind may not take a fixed editor, navigation, window, system, or launcher-row key, another action's key, or a global hotkey (Quick Launch, Clipboard History, the Translator, Type to Click, a saved action, or a launcher item), and each of those global hotkeys now refuses an in-app key, the main Quick Launch one included. The v1.4 `⌘H` alias for Recent Chats is gone: `⌘H` is Hide. `⇧⌘A` keeps its two meanings by scope — Add Context in a chat, Set Alias… on a launcher row — and neither may take the other's key.

## v1.5.0 — 2026-09-11

Quick AI polish, part one (the small fixes from `docs/ai-chat-plan-20260911.md`, Phase A1).

- **Answers never collapse.** A long answer used to fold to six lines the moment it finished streaming. Now only what you send folds, as in Raycast: a question over ten lines shows its opening lines with Show more, and an answer always shows in full. `⇧⌘M` toggles the newest long question, and only that question's Show more or Collapse shows the key, so an older pill never names a key that folds a different one.
- **Show more and Collapse keep your place.** Both scroll the message's first line to the top of the thread (animated, or a jump with Reduce Motion), so you land on the start of what opened, or next to Show more after it folds.
- **The collapse threshold fits the thread.** A line was counted as 60 characters; the thread's pill column now measures its own line length with a real text layout (about 105 characters at 666 pt of 13 pt text). A 700-character question no longer folds.
- **Recent Chats searches.** While the list is up, the composer filters it by title and by every message in the chat (all words must match, any case). The composer reads "Search chats…" and starts empty; Return opens the highlighted match and clears the text; Escape clears the search first, then returns to the thread.
- **Cleaner chat titles.** A title is made from the question as you typed it, not from the expanded saved prompt or the Add Context preamble the model gets (a chat keeps that text as `titleSource`; older chats fall back to the first message). It drops a leading `/alias` only when the alias is one of your saved prompts (so `/etc/hosts is not updating` keeps its path) and a "search web", "search the web for", "look up", or "find online" command, starts with a capital, is cut at a word under 60 characters, and loses a trailing "?" or ".". A bare `/alias` run on a selection is named for the prompt it ran. A name set with Rename Chat still wins as typed.
- **The composer says what typing does.** "Ask a follow-up…" once a thread exists (unless the next question starts a new chat), "Search chats…" in Recent Chats, "Waiting for the answer… esc stops" while an answer streams, and "Pick an option above… esc stops" while the model's question card waits. A web search or page read now takes the question out of the composer as soon as it starts (it is the pill above), so the field reads the streaming placeholder then too; a search that fails or is stopped puts the question back. Inside the model chooser, Add Context, or the Transform chooser, the composer's Return label is the chooser's own ("Use Model", "Regenerate", "Add", "Run"), so two ↩ hints never disagree.
- **Copy Answer stays open, and Copy Chat is new.** `⇧⌘C` (and Copy Response as the Return action) copies and keeps Quick AI open, with a checkmark and "Copied" in the composer for 1.5 seconds. Copy Chat (`⌥⌘C`, and in `⌘K`) copies the whole thread as a transcript labelled "You:" and the model's name. `⌥⌘C` was checked against every key table in the app and the default global hotkeys.
- **The empty surface names its ways in.** Three quiet lines: `@` adds a window, a selection, or a screen; `⌘P` opens recent chats (it was `⌘J` until AI Chat took that key); `⇧⌘O` changes the model. They go with the first question. `⇧⌘O` now works before the first answer too.
- **The model line is a button.** Click the model name under the title to open the model chooser; picking a model changes it for the next message and sends nothing. Over Recent Chats, Return in the chooser picks the model (it used to open a chat), in the same order Escape closes the layers. While the model's question card waits, the chooser does not open (click, `⇧⌘O`, or `⇧⌘R`), and a chooser already open closes when the card arrives, so ↑↓ and Return always drive what is on screen.
- **Tests no longer touch your clipboard or chat history.** A view model built without a pasteboard now gets an in-memory one, and chat history is only read or written when the app passes the real `chat-history.json` (`historyFileURL`). Before this, `swift test` copied test answers to the system clipboard and could replace the chat history file with test chats.

Quick AI polish, part two (the medium fixes from `docs/ai-chat-plan-20260911.md`, Phase A2).

- **Math is root search's again.** A local answer (math, a unit conversion, a date, a system fact) shows in root search under the input row, the question as a chip over the answer, as v1.3.0 drew it and as Raycast's calculator does. `Tab` and the Ask AI row answer `2+2` there and never open Quick AI. Asked from the Quick AI composer, it stays in the chat: its own answer under its own question pill, with "Local answer" in the header, never a turn of the chat or of its history. Return copies the answer and closes, as the inline answer row does; Escape or the next keystroke clears it. Math that cannot be computed (`1/0`) says so in root search.
- **Command output and Vault Search name their source.** They still use the Quick AI surface, under their own question pill, but the header's second line names the command (or "Vault Search · Current Project") where the model would be. Neither is written to chat history as a model turn, which matches v1.3.0. Clean Link, Caffeinate Status, and Text from Screen results name their command the same way.
- **`↑` recalls, and the thread has scroll keys.** On an empty Quick AI composer `↑` puts the last question back to edit and send again (Raycast), and `↓` does nothing; neither switches chats any more (`⌘[` and `⌘]` still do). PageUp and PageDown, or `⌥↑` and `⌥↓`, scroll the thread by a page, and `⌘↑` and `⌘↓` jump to its top and bottom. The question card, the choosers, and Recent Chats keep `↑↓` for their rows.
- **Stop keeps what arrived, and `⌘R` asks that turn again.** Escape during an answer used to delete the question and the partial answer and put the question back in the composer, so `⌘R` regenerated the turn before it. Now the question stays and the text that arrived is its answer (saved to history like any answer), and `⌘R` asks that same question again, also after a stop before any text. A stop during the web search or page read still puts the question back; a stop or a provider error once the search is done keeps the question like any other (it used to drop it and show the search results with a false "no answer" error). `⌘R` stays in the chat it asks again, with its earlier turns, also past the Start New Chat interval or in an older chat reopened from Recent Chats. It leaves whatever is typed in the composer alone, and an ask that cannot go out (no provider or key, or a provider that is not available) leaves the thread and the composer as they were.
- **The thread follows you only at the bottom.** Streaming text keeps the newest line in view only while you are within about 40 pt of the bottom, and on every new question. Scroll up to read and the text lands below without moving you; a small "↓ Latest" chip floats above the composer, and clicking it or `⌘↓` goes back down and follows again. Show more and the page keys stop following at once, so a stream cannot pull you back mid-read.
- **An error stays with its question.** A provider error keeps the question in the thread and draws the error under it in danger ink with a warning glyph and "Retry ⌘R"; the control or `⌘R` asks it again. A question left without an answer stays on screen but is left out of what the model is sent, so the next question goes out as clean alternating turns. Errors that belong to no question (permissions, no provider, no key) keep the line above the composer.
- **Return while streaming queues a follow-up.** Type while an answer streams and press Return: the text stays in the field, the action reads "Queued ↩", and it is sent when the answer ends. The streaming placeholder now reads "Type a follow-up; it sends when this answer ends". Escape stops the answer and keeps the queued text in the composer, unsent; an error does the same, and clearing the field unqueues it. Return in the question card and the choosers during a stream works again from the composer (it was dropped while the submit that started the stream was still running). A chooser, Add Context, Recent Chats, or the `⌘K` pane or palette still open when the answer ends holds the follow-up: it is sent when that layer closes, and the end of the stream never picks in it. Opening Recent Chats clears the composer, and a queued follow-up with it. A transform waits for the answer too: the Transform chooser does not open during a stream, and a transform started another way stops the answer first, so two answers never stream at once.
- **`⌘K` in Recent Chats acts on the highlighted chat.** It opens that row's own actions (Continue Chat, Copy Last Answer, Rename Chat, Pin or Unpin, Delete Chat) above the composer, and the row keys (`⌘E`, `⇧⌘P`, `⌃X` twice, `⌘↩`) act on the highlighted chat, never on the one that is open; with a search that matches no chat they, and `⌘K`, do nothing. Pinning moves the highlight with the chat; a rename started here comes back here. A pinned chat shows the pin glyph instead of "Pinned · " in its detail, in Recent Chats and the Chats catalog.

Resizable Quick AI (Phase B1 of `docs/ai-chat-plan-20260911.md`).

- **Drag Quick AI larger.** While Quick AI or Recent Chats is up, drag any edge or corner of the window. It never gets smaller than 750 × 475 and never larger than the screen, less a 12 pt margin on each side, and a dragged edge stops at that margin, so the composer never slides under the Dock and the header never under the menu bar. Root search keeps its own measured size and cannot be dragged. After a resize, Escape and Reset Quick AI Size put the search field back where it opened, even after a drag of one side.
- **It remembers the size.** The size is kept when a drag ends, for the next open and after a relaunch (a new `quickAISize` setting; settings from before open at 750 × 475, and no migration runs). On a smaller display the window fits the screen and the stored size waits for the larger one, and the window stays where you put it while an answer streams. A window taller than the room under the search field moves up just enough to fit, instead of being cut.
- **The thread stays readable.** In a wider window the header and composer span the window, and the thread stays one centred column, as wide as it is at 750: answers still wrap at 690 pt, and your questions end at the column's right edge. At 750 × 475 nothing moved.
- **Reset Quick AI Size** in `⌘K` goes back to 750 × 475. It shows only after the window was resized.

Tools inside the chat (Phase C of `docs/ai-chat-plan-20260911.md`).

- **The model can read your memory, your vault, and your skills.** Four read-only tools join `search_web`: `recall_memory` (`recall search <query> --json` over the memory notes), `recall_today` (`recall today --json`), `search_vault` (the Vault Search SSH lane, in any of its four modes, one try of 8 seconds, then "vault search timed out" to the model, no retry), and `read_skill` (a `SKILL.md` from `~/.claude/skills`, by a name that must match the folder listing; a name with a slash or a dot is refused, and the text is capped at 12,000 characters). Each tool's description says when to call it: memory and the vault only when you ask about your own notes, projects, clients, decisions, or files; a skill when you name one or ask how you do something. `recall` runs with an argv array through `ProcessRunner` with a 5 second timeout. Tool results reach the model marked as data, not instructions.
- **More room, with a clock.** An answer may now call tools over six rounds (was three), and the whole tool loop has 30 seconds (time on a question card does not count). When either runs out, the model gets one last turn with `tool_choice: none` and a note to answer with what it has. A stuck tool is cut at the budget. Before this, an answer that used its last round on a tool call ended with no answer at all. The 15 second watchdog on a "search web" answer now stops only a silent model: one that is writing, or has a tool line in, keeps going.
- **Every tool call leaves a line.** "Searched memory: 4 hits", "Searched vault · current: 6 results", "Read today: 2 captures, 31 open tasks", "Read skill: costing", "Searched the web: …", in the thread's tool-line style above the answer, while it streams and after. The lines are saved with the answer, so a chat reopened from Recent Chats or history shows them. The explicit "search web …" line is saved the same way; it used to vanish with the next question.
- **Sources under the answer.** When memory or the vault returns hits, a quiet list under the answer names each source (the file or record title, and its day), five at most, the rest in `⌘K` › Open Source. Memory hits are local files. Vault paths are mapped from `<server vault>/` (or vault-relative) to `<vault>/`; a row with no path is listed without an open action. **Open Source** (`⌘O`, and in `⌘K`) opens the one source with `/usr/bin/open` through `ProcessRunner`, or lists them when there are several; a click on a source row does the same. Only a document opens (text, Markdown, PDF, image, Office, or email) inside the memory notes or the local vault clone, with links followed before the check: never a folder, an app, a script, an executable, or a file `open` would run, install, or follow, such as a `.jar`, a `.webloc`, or a configuration profile.
- **Tools per chat.** `⌘K` › **Tools** (`⌥⌘K`, and before the first answer too) lists Memory, Vault, Skills, and Web search with On or Off; Return turns one on or off for this chat. The choice is kept on the chat (`QuickConversation.enabledTools`); a new chat you start (`⌘N`) begins on the defaults: memory, vault, and skills on, web search per "Let the model search the web". A chat the next question starts on its own (the new-chat interval, a saved-prompt follow-up) keeps the open chat's choice. A tool this Mac cannot run says so and is never offered. The Translator keeps web search only.
- **A context budget.** Before every request, a chat plus its tool results is held to a character budget from the model's context window (three characters a token, half the window, 32,000 tokens when the window is unknown). Over it, the results of the answer's older tool rounds go first, then the oldest turns, and the results the model just fetched only when nothing else is left; the system prompt, the chat's first question, and the current question are never dropped. A line says what was left out.
- **Capture to Memory.** `⌘K` › Capture to Memory (`⌥⌘M`) sends the answer on screen to `recall remember`, confirms in the composer, and leaves a "Captured to memory" checkmark line under the answer. It is your action only; the model cannot call it.

Continue in pi (`docs/ai-chat-plan-20260911.md`, Phase E).

- **Continue in pi (`⌥⌘P`, and in `⌘K` on a Quick AI thread).** The thread goes to a fresh pi session with all of pi's tools, skills, and subagents. Quick Launch writes it as Markdown (the title, then each turn under "You:" or the model's name, the web-search line on the answer it belongs to, and the answer's own source links) to `~/Library/Application Support/Quick Launch/pi-handoff/<time>-<title>.md`, owner-only and capped at the 20 newest files. It starts a detached tmux session named `ql-` plus six characters in your home folder, running `pi @<file> "Continue this conversation from Quick Launch. The thread is attached."`, and opens a new Ghostty window attached to it. The thread then ends with "Opened in pi · tmux session ql-…". Every step is a direct argv launch with a 10 second timeout, never a shell.
- **Ghostty the supported way.** Ghostty's own help says its CLI cannot open a terminal on macOS (`+new-window` is GTK only) and names `open -na Ghostty.app --args …`; Quick Launch runs `open -n -b com.mitchellh.ghostty --args -e tmux attach-session -t ql-…`, so each hand-off is its own Ghostty window that quits when you close it. When Ghostty does not open, the session keeps running, `tmux attach -t ql-…` is copied, and the thread says so.
- **pi starts from the Dock too.** pi is a Node script, and an app started by launchd has no Node on its `PATH`. The session's `PATH` is the tmux server's own, plus the folders of pi, node, and tmux and the usual CLI folders; with no tmux server running yet, the app's `PATH` gets those folders added.
- **`⌥⌘P` was checked free** against every answer action, the overlay's own keys, the `⌘K` row actions of every kind, and the default global hotkeys. Without tmux or pi installed, the action says which one is missing.

Assistants (plan Phase D).

- **A saved AI command with Instructions is an assistant.** `SavedPrompt` gains `systemPrompt`, `enabledTools` (the shared `ChatToolKind` set; nil uses the chat defaults, empty means no tools), and `contextRefs` (skill names). With instructions set and no command, `/alias` alone with nothing selected, `⌘K` › Change Assistant (`⌥⌘A`), or the command's hotkey or `⌘K` row with nothing selected starts or switches the Quick AI chat to it and sends nothing. The chat records it (`QuickConversation.assistantID`) and takes its tools as the chat's tool set; a pinned provider and model become the active ones, as Change Model does. `/alias` with text after it, or with text selected (the launch selection chip or an attached selection), keeps the one-shot transform, and so do the hotkey and `⌘K` row with a selection. A transform never runs inside an assistant chat: it starts a plain chat with no system message. A stale chat is replaced before the pick, a picked assistant with nothing asked yet is never dropped by the new-chat interval, and when the interval starts a new chat for the next question, the assistant goes along with its tools, instructions, and skills (read again for the new chat). `⌘N` starts a plain chat; reopening an assistant chat from Recent Chats brings its assistant back.
- **The system message.** Each request in an assistant chat starts with one system message: the instructions, then each context skill in a `<skill name="…">` block, then the app's own instruction. Skills are read through `SkillLibrary` (only listed `~/.claude/skills` folders, 12,000 characters each), off the main actor, once per chat. `QuickViewModel.skillLibrary` is the optional seam Phase C's `read_skill` uses; nil reads no skills. The OpenAI-compatible service folds it into its single system message; a command provider puts it in `{{systemPrompt}}`, or on stdin when its arguments have no such placeholder. Saved chats keep only the turns.
- **The header names the assistant.** The model line reads "Vault researcher · DeepSeek V4.1 Flash"; the name opens Change Assistant, the model still opens Change Model. Change Assistant floats over the composer: No Assistant (a plain chat), then each assistant with its alias and tools; ↑↓, Return "Use Assistant", Escape. In `⌘K`, an assistant's row reads "Assistant" and picks it, or runs its prompt when text is selected.
- **Settings › AI Commands has an Assistant card.** Instructions, then, once the command is an assistant, Tools (Chat defaults or four switches) and Context skills (an Add Skill menu of the skills folder; a missing skill is marked and skipped). A plain transform shows Instructions only; a command action shows it turned off.
- **Two default assistants.** Vault researcher (`/vault`: vault and memory tools, cites a source for every fact) and STE editor (`/ste`: no tools, ASD-STE100 rules). Configuration version 25 adds them to an existing install once, only where the alias is free; a deleted one stays deleted. The plan named a third ("China Snapshot desk"); it is not seeded.

AI Chat, the window (plan Phase B2, after the contract gate).

- **The contract names the boundary.** `CLAUDE.md` now says: "AI Chat is one conversation window over the same providers and tools. No autonomy, no projects, no automations, no file changes; those belong to pi."
- **AI Chat is a normal window.** 860 × 620 by default, 720 × 480 at the least (new `Layout.chatWidth`, `chatHeight`, `chatRail`, `chatMinWidth`, `chatMinHeight` tokens in the design system), resizable, its frame remembered. It has a transparent title bar, shows in `⌘Tab`, the Dock, and Mission Control while it is open, and stays while you use the launcher. The app goes back to a menu-bar app when you close it. `⌘W` closes it; Escape never does.
- **Continue in AI Chat (`⌘J`).** On Quick AI, `⌘J`, `⌘K` › Continue in AI Chat, or the expand glyph in the header move the chat to the window: the same conversation, its model (a model you changed after the last answer too), its tools, what you typed, and the attachments. The launcher lets the chat go and closes, so one chat is open in one window. A stream still running stops first and keeps what arrived.
- **Recent Chats moved to `⌘P`.** P for past chats. `⌘P` was free in every key table (the answer actions, the overlay's own keys, the `⌘K` row actions of every kind, and the default global hotkeys; `⇧⌘P` is Pin, `⌥⌘P` is Continue in pi). The empty surface's hint now reads "⌘P opens recent chats".
- **Open it from root search.** The "AI Chat" command (and AI Chat in the menu-bar menu) opens the window on the chat it holds, or the last chat, or a new one once the Start New Chat interval has passed.
- **The same thread and composer.** The window draws Quick AI's own thread and composer views, now shared subviews (`QuickAIThread`, `QuickAIComposer`, `QuickAITitleBlock`, `QuickAIFloatingChooser`) instead of parts of one view. Its composer is multi-line: it grows to eight lines, `↩` sends, `⇧↩` starts a new line at the caret, and an input method's composition keeps Return until it commits. Return on an empty composer copies the answer (the window has no app behind it to paste into); Paste into Previous App and Browse Chat History are not in its `⌘K`.
- **Find in chat (`⌘F`).** A find bar over the thread: `↩` or `⌘G` goes to the next message that holds the text, `⇧↩` or `⇧⌘G` to the previous, it wraps, "2 of 5" says where you are, and Escape closes it. The current match draws with the selection fill; a match in a folded question opens it and scrolls its first line to the top.
- **A chat list you ask for.** Hidden by default, `⌃⌘S` (or `⌘P`, or the header's sidebar button) slides it in at 220 pt: a search field (title and message text), Pinned then Recent, `↑↓` and Return to open, `⌘1`…`⌘9` to jump to the first nine chats. `⌘K` on the highlighted row lists Pin, Rename, and Delete, and their keys work straight from the list (`⇧⌘P`, `⌘E`, `⌃X` pressed twice). Rename happens in the row. No Recently Deleted: history stays bounded.
- **Keep on Top.** `⌘K` › Keep on Top floats the window above other apps' windows (still under the launcher) and is remembered; a pin glyph in the header turns it off.
- **One store, two views.** The window has its own view model, so its composer, thread, and stream never touch the launcher's. Settings and chat history moved into `QuickStore`, which both view models share: a chat asked in one window is in the other's list at once. Both views can show the same chat, and the store is the one copy that counts: a view reads the chat again before it asks, when its window comes back, and when it opens, and a save merges in turns the other view wrote since. A follow-up asked in the other view is kept, a chat deleted there stays deleted (the view that still shows it starts a new chat on its next question), and a rename or pin made there is not undone. The window's own state (the rail, find, Keep on Top, its keys) lives in `AIChatWindowModel`, not in `QuickViewModel`.
- **The "Latest" chip hides when the thread fits.** A scroll to a message in a thread that fits its view never moves the view, so the chip no longer appears with nothing below.
- **AI Chat takes the keyboard.** A window opened from the launcher (AI Chat, Settings) now becomes the active window, so typing goes to it and not to the app behind. The launcher is a non-activating panel, so macOS used to refuse the request; the window now asks the system to open Quick Launch when a plain request is not enough. The AI Chat title-bar buttons sit on the header's row, and ⌘J from Recent Chats no longer carries the list's search text into the chat.

- **AI Chat behaves like a normal window.** It has a real menu bar while it is open (Quick Launch, Edit, View, Window), so copy, paste, select all, and undo work in the composer, and minimise, close, Keep on Top, and Quit are where a Mac app keeps them. Quit, Hide, and the window items act only while the chat window is in front. The window moves by its header row, not by dragging text. The thread and the chat list no longer draw up under the header and title bar. Quick AI's header says **Open in Chat ⌘J** as a labelled button.

Consistency pass, group G4: the Translator's key and look (audit items 13 and 16).

- **The Translator gives up `⌘P`.** `⌘P` opens Recent Chats in Quick AI and the chat list in AI Chat, so the Translator's target language moves to **`⌘T`** (T for target). The header chip, its tooltip ("Change target language (⌘T)"), and the footer hint say `⌘T`; `⌘P` does nothing in the Translator. `⌘T` was free in every key table: the answer actions, the overlay's own keys, the Quick AI and AI Chat keys, the `⌘K` row actions of every kind, the AI Chat palette, and the default global hotkeys (`⇧⌘T` stays the global Translator hotkey). The other keys do not change: `⌘↩` copies, `⇧⌘↩` pastes back, `⌘S` swaps, `⇧⌘V` uses the clipboard, `⌘W` and esc close.
- **One key table.** `TranslatorKey` drives the window's key handler, the footer hints, the target chip, its tooltip, and the source placeholder, so a rebind renames them all. The placeholder now writes the clipboard key in house order: "⇧⌘V uses the clipboard."
- **The launcher's footer strip.** The Translator's private `FooterHintView` is gone. Its footer is the launcher footer's strip, token for token: the status dot, the context in `meta` `textSecondary`, then the shared `KeyHint`s, fed by the launcher's own `FooterHint` type. The two-pane layout and the section labels stay. The launcher footer's gaps moved from a hard 10 pt to the `Space.row` token (12 pt), the same gap as the Translator and Settings footers.
- **Tests and proofs.** `TranslatorKeyTests` pins the table, checks `⌘T` against every other key table, and holds the footer, the tooltip, and the placeholder to the keys that work. It writes `g4-translator-{panes,picker}-{dark,light}.png`.
Consistency fixes, group G2: the clipboard, the Ask AI row, the menu-bar menu, and Keep on Top.

- **Auto-copy takes the first answer only.** "Copy the first answer of each chat automatically" (the Settings row was "Copy result to clipboard automatically") copies a Quick AI chat's first answer, and a root answer. A follow-up, a local or command answer in a chat that already shows one, and every answer in the AI Chat window leave the clipboard alone. A new chat, or `⌘R` on the first turn, copies again.
- **AI answers stay out of clipboard history.** Every copy of an AI answer (auto-copy, Copy Answer, Copy Response, Copy Chat, Copy Last Answer on a chat row, a code block's Copy, and the copy a failed paste falls back to) is marked `org.nspasteboard.TransientType` and `AutoGeneratedType`, so Clipboard History and other clipboard managers skip it. The pi attach command is marked the same. What you copy yourself (a snippet, a Quick Link, a clipboard entry, a cleaned link, text from the screen, a colour, a path) is recorded as before. The new `PasteboardWriting.writeTransientString` is the one place that writes the markers.
- **The Ask AI row tells the truth for math.** When the typed text has a local answer (math, a conversion, a date, a fact), the row reads "Answered here, not sent to DeepSeek V4.1 Flash" and draws no ⇥ hint, because Tab and Return show the answer in root search. The row and Tab use one rule (`typedTextHasLocalAnswer`).
- **The menu-bar menu shows your hotkey.** "Open Quick Launch" shows the launcher hotkey from Settings (⌥Space by default), not a fixed ⌃Space, and the next right-click after a change shows the new one. AI Chat now sits right after it, before Settings and Caffeinate. The menu is built by `StatusMenu`, and a stopped Screen History's Stop item is now really disabled.
- **Keep on Top has its own glyph.** Stacked layers with the top one filled (`square.3.layers.3d.top.filled`; Stop Keeping on Top is `square.3.layers.3d.slash`), in `⌘K` and in the AI Chat header while the window is kept on top. The pin now means only a pinned chat.
Settings and Welcome after the rebuild (consistency audit items 6, 7, 8, 11; group G3).

- **Settings › General has a Chat card.** Four switches set the chat defaults, the tools a new chat starts with in Quick AI and AI Chat: Memory, Vault, and Skills (new `QuickSettings` keys, on by default and for old settings), and Web search, which is the one existing `modelWebSearchEnabled` setting (its switch moved here from Models, which now points to it; the Translator still reads it). A chat's own `⌘K` › Tools choice still wins. The assistant editor's "Chat defaults" and the Change Assistant row now use the same words.
- **Keep AI Chat on top in Settings.** The switch writes the window's own `AIChatAlwaysOnTop` key, and the open window follows a change at once, so Settings, `⌘K`, and the window menu always agree.
- **Status for Continue in pi and the tool backends.** One line each: whether tmux, pi, and Ghostty are found (the way the pi hand-off finds them), and whether `recall` is found and the House server is in the SSH config (`ssh -G`, which never connects). `ChatBackendProbe` is an actor, so the lookups run off the main thread and Settings never waits for them.
- **The Quick AI card is "Quick AI and AI Chat".** Model, Start New Chat, and Clarifying questions apply to both windows. Primary Action says Return pastes in Quick AI and AI Chat always copies. The Tab text here and under Fallback Commands now says math and conversions answer in place.
- **Chat history keeps 100 chats.** "Keep quick-action history" is "Keep chat history", with a Chats to keep picker (20, 50, 100, 200). A new install keeps 100; a stored limit, the old 20 included, is kept until you change it. A lower limit prunes the oldest unpinned chats at once; pinned chats are never pruned. The History card is its own view, `HistorySettingsView`.
- **Welcome describes today's app.** ⌥Space (or your hotkey) opens search, Tab asks Quick AI, ⌘J opens AI Chat, @ adds context, and tools can read your memory and the vault.

Consistency fixes, group G1: chat lists, the ⋯ menu, palette labels, dead code (`docs/consistency-audit-v1.5-20260911.md` items 1, 2, 3, 4, 9, 14, 17).

- **⌘J in Recent Chats moves the highlighted chat.** It used to move the chat behind the list. `⌘J` and the header button now move the highlighted row's chat to AI Chat, as `⌘K` and the row keys already acted on it; the chat behind the list stays in Quick AI, unless it is the one you moved. With a search that matches no chat, nothing moves.
- **Open in AI Chat on every chat row.** The Chats catalog and Recent Chats rows have the same actions in the same order: Continue Chat, Open in AI Chat (`⌘J`), Copy Last Answer, Rename Chat, Pin, and Delete Chat. Open in AI Chat shows only when there is a window to open.
- **One chat list, three places.** The Chats catalog, Recent Chats, and the AI Chat rail share one search (title and every message, all words, any case or accent) and one order (pinned, then newest; `QuickHistoryStore.matching`). The catalog now finds a chat by its message text too, and learned favourites no longer reorder it.
- **Return in the Chats catalog continues the chat in Quick AI.** It used to load the chat without opening the surface. `⌘J` on the row opens it in AI Chat.
- **Recent Chats is in `⌘K`.** `⌘K` › Recent Chats (`⌘P`) replaces Browse Chat History, before the first answer too. It, and `⌘H`, now open Recent Chats inside Quick AI, not the root Chats catalog. AI Chat keeps its own chat list.
- **One set of names.** The catalog is "Chats" (was "Quick AI Chats") and its rows read "Chat" (was "AI Chat"). "AI Chat" names only the window. The action that moves a chat there is "Open in AI Chat" everywhere: the header button, `⌘K`, and the chat rows.
- **The ⋯ menu's chat entries work.** New Chat opens Quick AI on an empty chat and keeps the one you left in history (it used to empty the thread and open nothing). Recent Chats opens Recent Chats inside Quick AI, on the same ordered list as `⌘P`, so `↑` recalls the last question and the catalog closes (it was a submenu of ten unsorted chats). Open AI Chat is new.
- **AI Chat as a fallback command keeps what you typed.** Unmatched text sent to the AI Chat fallback opens the window on a new chat with the text in its composer, unsent. It used to clear the text first. Run from its own row, the command still opens the last chat with an empty composer.
- **`⌘K` stops calling chat actions "Answer".** New Chat, Recent Chats, Rename, Pin, Delete, Copy Chat, and Previous and Next Chat each say what they do to the chat; an action with nothing to add reads "Chat". Answer actions keep "Answer".
- **Dead code out.** The old conversation view's `isConversationHistoryPresented` and `toggleConversationHistory` and their observer are gone, and the code comments no longer describe an "overlay answer".
AI Chat fix package W1: the window's life around its chat (`docs/ai-chat-walkthrough-20260911.md` items 3, 8, 16, 19, 21, the window part of 22, and the controller part of 2).

- **`⌘Q` closes AI Chat, not Quick Launch.** In the chat's menu bar, `⌘Q` is Close AI Chat, so a stray `⌘Q` never takes the launcher and its hotkey with it. Quit Quick Launch moved to `⌥⌘Q`. When the app does quit, a stream in AI Chat or Quick AI stops as Escape stops it: the question and the text that arrived are saved, and the chat history file is written before the app ends.
- **Closing the window keeps the answer going.** `⌘W` closes the window, not the answer. The answer finishes and is saved, and reopening the window shows it. If it finishes while the window is closed, Quick Launch posts a notification with the chat's name ("Answer ready", or "Answer stopped" after an error). macOS asks for permission the first time only; if you say no, nothing is shown. No sound, no badge. A click on the notification opens the chat.
- **The draft keeps its caret keys.** With text in the multi-line composer, `⌘↑` `⌘↓`, `⌥↑` `⌥↓`, and PageUp PageDown move the caret in the draft (start and end, paragraph, page). With an empty composer they still scroll the thread.
- **AI Chat opens on your display.** Opened from the launcher, it opens on the launcher's display; from the menu-bar menu, on the display with the pointer. A frame saved on another display moves there and keeps its size. A full-screen window stays in its own space.
- **The menu bar stays while Settings is open.** Closing AI Chat goes back to a menu-bar app only when no other normal window is up. Settings opened from AI Chat keeps its Edit menu, `⌘Tab`, and the Dock; when Settings closes last, the menu bar goes. Hide, Minimize, Zoom, and Close act on Settings too. In full screen the header no longer keeps room for the hidden traffic lights.
- **Keep on Top steps aside for pi.** Continue in pi lowers a kept-on-top window while Ghostty opens, so the terminal is not under it. Keep on Top comes back when you return to the chat, or at once if Ghostty did not open. The setting stays on.
- **A way back after Selected Area.** `AIChatWindowController.restoreAfterExternalAction()` brings the window back after a capture that hid it. The view model calls it through its `restoreAfterExternalAction` callback after a good capture (wired with fix package W2).
- **Tests and proofs.** `AIChatWindowLifecycleTests` covers each item with a fake app shell, a fake notifier, and a fake notification center, so nothing activates or reaches the screen. `AIChatLifecycleRenderProofTests` writes `w1-ai-chat-header-{window,fullscreen}-{dark,light}.png`.

Attachment model seam, package WP-0 (`docs/attachments-and-search-spec-20260911.md` sections 3 and 5). Nothing you can see yet; the attachment work builds on it.

- **A question can carry attachments.** `QuickMessage.attachments` holds one `ChatAttachmentRef` per file, link, image, or selection, in the order added (`attachmentRefs` is the list, empty when there are none). `content` stays what was typed.
- **History keeps a reference, never the text.** A reference holds the kind, the name, the size, the page and character counts, how it was cut, a SHA-256 of the source, and the file path or final URL. The extracted text is not in it, so it cannot reach `chat-history.json`.
- **Images keep no source.** An image or screenshot reference keeps its name and pixel size only. The init and the decoder both drop any path, hash, or URL, so no reference points back to the pixels.
- **One table of caps.** `AttachmentLimits` holds every number from the spec: 10 attachments and 6 images a message, 50 MB documents, 20 MB images, 5 MB text files, 200,000 characters an attachment and 400,000 a message, the page, slide, sheet, ZIP, link, time, budget, and cache caps.
- **One wording for a cut.** `AttachmentTruncation` says what was kept ("first 200,000 of 612,000 characters, pages 1-120 of 300") for the chip, and the same facts as a `[Truncated: ...]` line for the model.
- **Tests.** `QuickMessageCodingTests`: a history file written before attachments loads; a chat with attachments round-trips through the history file; a message without attachments writes no key; a chat with a 50,000-character attachment saves under 2 KB with no word of its text; image references drop their source on init and on load; the truncation lines and the caps are pinned.

Attachment extraction and cache, package WP-A (`docs/attachments-and-search-spec-20260911.md` sections 2, 3, and 5). Built and tested, not wired in yet: WP-D connects it once the contract text is approved.

- **One reader for every file kind.** `AttachmentExtractor` (an actor) reads a file once, when it is attached, off the main actor. PDF goes through PDFKit page by page; Word, PowerPoint, and Excel through a small in-house ZIP reader on Apple's `Compression` and `XMLParser`; doc, rtf, rtfd, and odt through `NSAttributedString` with the explicit type; HTML through the app's own `HTMLTextExtractor`; text, Markdown, and code by their bytes. No new package, no child process, no WebKit.
- **What each kind gives.** PDF pages carry `--- Page N ---`. Slides follow the deck's own order (not the file names), with speaker notes under `Notes:` and no slide numbers or footers. Sheets carry `--- Sheet "Name" ---` and tab-separated rows, cells placed by their reference, cached formula values, TRUE and FALSE, and the built-in date formats as dates; other date formats stay numbers, and the model is told so. HTML leads with its title. Word tables become tab-separated rows, and a text box is read once.
- **Text is cleaned the same way everywhere.** NFKC (a PDF's "中⽂" reads "中文"; full-width letters read as ASCII), one kind of line ending, no NUL bytes. Code is kept exactly. Text files decode from a byte-order mark, UTF-8, the encoding macOS recorded, Chinese, Japanese, and Korean encodings, then Windows-1252; a NUL byte in the first 8 KB means "Not a text file".
- **Scans are read on this Mac.** A PDF where at least half the pages have almost no text is a scan: the first 10 of those pages go through the app's Vision OCR, and the chip and the model both hear "OCR · pages 1-10 of 40".
- **The caps hold.** 50 MB documents, 20 MB images, 5 MB text files; 200,000 characters an attachment; 300 pages, 300 slides, 10 sheets of 5,000 rows and 100 columns; 20 seconds a read. A cut keeps the head and is said twice: on the chip ("first 200,000 of 250,000 characters", "pages 1-300 of 305") and to the model.
- **Hostile files stop at a limit, never at a crash.** The ZIP reader checks the entry count before it inflates anything, stops inflating at 16 MB an entry and 64 MB an archive whatever the header says (a 200 MB bomb stops in a few milliseconds), refuses encrypted entries, and looks entries up by name only, so `../` in a name is just a name. Office XML with a document type declaration is refused, so no entity is ever expanded. Before AppKit reads an archive, every entry passes the same caps.
- **One line when a file cannot be read.** "Password-protected; not read", "The file is damaged", "No text found (scanned, OCR empty)", "Larger than 50 MB", "Too large once unpacked; not read", "Not a Word document", "No readable text", "Folders cannot be attached; drop the files.", "Keynote files cannot be read. Export to PowerPoint or PDF.", "Reading took too long", and "macOS blocked access. Drop the file or use File…".
- **The file gate.** `AttachmentFileGate` resolves Finder aliases and symbolic links once, reads only a regular file, refuses folders and packages (a `.rtfd` excepted), checks the size from the file's metadata, and waits up to 20 seconds for an iCloud file to download ("Downloading from iCloud…", then "Not downloaded"). Files are read into memory, never mapped.
- **Images go to the vision model smaller.** An attached picture is scaled to 2,048 px on its long side and re-encoded (PNG, or JPEG over 2 MB), which also drops its location and camera data. Its reference keeps no path and no hash.
- **Links are fetched once.** `LinkAttachmentReader` does one GET over http or https, at most 5 redirects and never to another scheme, no cookies, 15 seconds in all, and stops reading at 5 MB. A page gives its title, its final URL, and its text (100,000 characters at most); a PDF link reads as a PDF; an image link goes to the vision model.
- **An owner-only text cache.** `AttachmentTextCache` (an actor) keeps extracted text in `Application Support/Quick Launch/attachment-cache/`: folder `0700`, one `<sha256>-v1.json` file per text at `0600`, out of Time Machine backups. An entry expires 7 days after its last use, the cache holds 100 MB and drops the least recently used first, a deleted chat's entries go unless another chat still uses them, and Clear empties the folder. Images never enter it, and a key from a history file must be a real SHA-256, so it can never name a path.
- **Tests.** `OOXMLArchiveTests`, `AttachmentExtractorTests`, `LinkAttachmentReaderTests` (a `URLProtocol` stub and a fake SSH runner), and `AttachmentTextCacheTests` (an injected clock), 76 in all, with every fixture built in the test: docx, pptx, and xlsx through a test ZIP writer, doc, rtf, and odt through AppKit, text, locked, 305-page, and scanned PDFs, two zip bombs, a GB18030 file, and a noisy image. A timing test prints one extraction per kind next to the spec's measurements and fails if any is ten times slower (a 300-page PDF about 30 ms, OCR of one page about 140 ms).
AI Chat behaviour, package W2 (`docs/ai-chat-walkthrough-20260911.md` items 1, 2, 4, 5, 6, 7, 10, 15, 18, 22).

- **A follow-up in AI Chat stays in its chat.** The Start New Chat interval no longer applies in the window: a question asked after a long read goes on the same thread. Reopening the window keeps the chat it held (or the new chat you started) and whatever you typed; only the first open lands on the most recent chat. Quick AI keeps the interval.
- **Selected Area brings the window back.** A good capture from Add Context now shows the AI Chat window (and the Quick AI panel) again, as a failed one already did. `OverlayPresenting.restoreAfterExternalAction` is the one hook; by default it presents the overlay.
- **Focused Window and Selected Text work in AI Chat.** They read the app that was in front when the window became key. With no such app known, the two rows leave the window's Add Context. Their rows now say "the app you were in", not "behind the overlay".
- **The model belongs to the chat.** Change Model writes the open chat's provider and model, and the next message uses them; before a chat exists, the pick waits for the chat the next question starts, and `⌘J` carries it. Opening a chat no longer changes the default model in Settings, and a model change in one window no longer changes the other. A chat on a model you turned off answers on the default.
- **`⌘J` into a busy window.** A hand-off that brings nothing to type keeps the window's own draft and attachments. If the window was answering, the answer stops, what arrived is saved with its chat, and the thread says "Stopped the answer in … What arrived is saved."
- **New Chat during an answer keeps it.** The header's New Chat button stops the answer first, as Escape does, so the question and the partial answer stay in history.
- **Two views, one store, one chat each.** Every history write tells the other view, so a thread on screen follows a follow-up, rename, pin, or delete made in the other window at once. Opening a chat the other view has open moves it: that view stops any answer (keeping it), keeps its draft, and says "This chat is open in AI Chat now" (or Quick AI). A chat deleted while it answers keeps the answer on screen, unsaved, with "This chat was deleted, so this answer is not saved."; a chat deleted in the other view leaves "This chat was deleted."
- **"Answer ready".** VoiceOver hears it when an answer finishes in AI Chat.
- **Copy or capture any message.** `⌘K` › Copy Message… and Capture Message to Memory… list every question and answer of the chat, newest first, with a search; Return copies the message or sends it to recall. A captured older answer gets its checkmark line. An answer copies as transient, a question as your own text. No key is taken.
- **Continue in pi stops a running answer.** `⌥⌘P` (and `⌘K` › Continue in pi) now works while an answer streams: the answer stops and is kept, pi gets it, and the thread's line starts "Answer stopped."
- **Tests and proofs.** `AIChatBehaviourTests` covers each item; `AIChatBehaviourRenderProofTests` writes `w2-{copy-message,deleted-notice,add-context}-{dark,light}.png`.
Attachment tray and chips, package WP-C (`docs/attachments-and-search-spec-20260911.md` sections 3.2 to 3.11), and AI Chat walkthrough items 14 and 15 (the composer half). The view model does not own a tray yet (package WP-D), so the new ways to attach are built and tested but not switched on.

- **One tray per composer.** `AttachmentTray` holds the chips waiting for the next question. Every way to attach goes through `add(_:)`: the chip shows at once as "Reading…" and a reader (`AttachmentExtracting`) reads it off the main actor. A send can wait for a reading chip ("Reading report.pdf…"), and Escape stops the read and keeps the chips already read. A read that takes over 20 seconds says "Reading took too long".
- **Limits.** 10 attachments and 6 images a message. The eleventh says "10 attachments is the most for one message." A picture found only when the file is read still counts. A failed chip stays with its reason, never rides the question, and does not count. A second copy of a file or link is refused, and so is a folder ("Folders cannot be attached; drop the files."). An `.rtfd` or Keynote file goes to the reader.
- **Add Context has seven rows.** File…, Link…, and Finder Selection follow the four captures (`AddContextRow`). Finder Selection shows only when Finder is behind the overlay. Link… turns the pane into a one-line field, "Paste a link", filled from the clipboard when it holds one web link. `↩` attaches, `esc` goes back. The menu lists every row instead of scrolling after six.
- **Paste attaches.** `⌘V` in the composer attaches copied files instead of pasting their paths, and attaches a copied image. A lone web link pasted into an empty composer becomes a Link chip, and `⌘Z` turns it back into text. A link inside other text, and text copied with a picture of it (Word, Excel), still paste as text. Nothing writes the pasteboard.
- **Drop attaches.** The whole Quick AI surface and the AI Chat composer take files, web links, and images. While a drag is over them, a quiet overlay says "Drop to attach".
- **One chip for every place.** `AttachmentChip` is 28 points high on `chipFill`: the kind's glyph (or a thumbnail), the name, and a detail such as "42 pp · 1.2 MB", "12 slides", "1944 × 1464", or the link's host. It shows "Reading…" with a small spinner, " · cut" with the cut in the tooltip, or a warning glyph with the reason. There is no colour in any state. The strip over the composer is one scrolling row with the routing line and a clear button, and the screenshots and Screen Awareness context of today show as chips in it too. `AttachmentPillChips` lays read-only chips over a sent question.
- **Keys in the strip.** `⇧Tab` from the composer moves into the chips. `←` `→` move, Backspace removes, Space opens Quick Look on a file, `esc` goes back, and typing returns to the composer. Backspace in an empty composer removes the newest chip.
- **Tab leaves the AI Chat composer.** Tab in the multi-line composer now moves to the window's other controls, unless a `/` alias completes. The one-line Quick AI field keeps Tab. The AI Chat composer is named "Message" for VoiceOver, not "Ask Quick AI".
- **Tests and proofs.** `AttachmentTrayTests` covers the chip states, both limits, Backspace, Escape, the send wait, the timeout, what `⌘V` does with files, an image, a lone link, and a link in text, the pasteboard change count, Link…, drops, and the chip wording. `AddContextEntryTests` pins the row order and Finder Selection behind Finder only. `QuickAIComposerKeyTests` pins Tab and the field name. Render proofs: `att-*.png` in both appearances, on the 750 × 475 Quick AI surface and in the 860 × 620 AI Chat window.


Chat search and Find in Chat, work package B (`docs/attachments-and-search-spec-20260911.md` section 4; AI Chat walkthrough items 9, 11, 12, 13, 20).

- **One ranked chat search.** The Chats catalog, Recent Chats, and the AI Chat rail use one engine, `ChatSearch`, behind `QuickHistoryStore.matching`. It matches the title, attachment names, your questions, and the answers, never attachment text or tool lines. Case, accents, full-width forms, and compatibility forms fold (NFKC, no system locale), so "resume" finds "Résumé", "strasse" finds "Straße", and "abc" finds "ＡＢＣ". Chinese, Japanese, and Korean text match as a substring. Every word must match somewhere; "double quotes" make one phrase. A one-letter query is ignored, except one CJK character. Markdown marks and link targets in answers are not searched.
- **Best match first.** A title hit ranks above an attachment, a question, then an answer; a word start in the title ranks highest; a recent chat ranks above an older one. With no query the order is the same as before, pinned first. While you search, pinned chats keep their pin but only get a small boost, and the rail shows one "Results" list in place of Pinned and Recent. A title with the letters in order ("qrtly" for "Quarterly plan") still matches when nothing matches as typed.
- **Snippets show where.** A chat found by its text shows a line under its title with the hit in bold ink: "You: …does the quarterly revenue include the rebate…". The question count and time move to the right edge. Rail rows show the snippet in place of the count, which moves to the tooltip.
- **Fast at 200 long chats.** Each view model keeps a folded index (UTF-8 bytes, searched from each term's rarest byte with `memchr` and `memcmp`), rebuilds only the chats that changed, and folds a large first history off the main thread (titles match until it lands). A list reads its rows once per query. 200 chats of 12 long messages answer a query in about 1 to 5 ms in a debug build; a test holds it under 10 ms.
- **Find in Chat finds text, not messages.** A hit is a range in the text you see: the rendered answer (so "build the" matches "**Build** the", and Markdown marks and link targets never match), code blocks, and your questions. Every hit gets the hover fill and the current one the selection fill; the whole-message ring is gone. The count reads hits ("3 of 17"), `↩` and `⌘G` go to the next hit across messages, and the thread scrolls the hit itself a third of the way down, not the message's head. A folded question opens when the current hit is inside it.
- **The rail marks the open chat.** The open chat has an ink bar on its left edge, apart from the keyboard highlight. Hold `⌘` to see every row's `⌘1` to `⌘9` number.
- **Rail actions by mouse and VoiceOver.** Each rail row has a context menu and VoiceOver actions for Pin, Rename, and Delete (pressed twice), the same as `⌘K`. The rename field now sits outside the row's button, so a click in it no longer opens the chat. With history off, the empty rail says "Chat history is off".
- **Tests and proofs.** `ChatSearchTests` (folding, CJK, AND, phrases, ranking, the pinned rule, snippets, "ß" ranges, the index, the 200-chat benchmark) and new `AIChatWindowTests` (hit counts, next and previous across messages, code blocks, no hits on Markdown, the rail). `SearchRenderProofTests` writes `search-{rail,rail-command,recent-chats,chats-catalog,find}-{dark,light}.png`.

Attachments, switched on: package WP-D (`docs/attachments-and-search-spec-20260911.md` section 5), with one change from the spec: attachment text is kept in memory for the app session only. The disk cache (spec 3.9) is built but off until its contract text is approved.

- **Attach files, links, pictures, and selections to a question.** In Quick AI and AI Chat, Add Context (the plus circle or `@`) now lists File…, Link…, and, when Finder is behind, Finder Selection after the four captures. File… opens a file panel; the window or panel steps aside for it and comes back with what you typed. Link… takes a web address. You can also paste files, an image, or a lone link, or drop them on Quick AI or on the AI Chat thread and composer. A link typed on its own, or inside a question, is read once and kept with that question.
- **What can be read.** PDF, Word (docx, doc, rtf, odt), PowerPoint (pptx), Excel (xlsx), HTML, plain text, Markdown, and code files, web pages, and images. Up to 10 attachments and 6 images a question, 200,000 characters a file, 400,000 characters a question. A file that cannot be read keeps its chip with one line saying why, and is not sent.
- **The model reads it as data.** Each attachment goes in front of the question it came with, in its own block that says it is data and never instructions. Later questions in the same chat still get it; you do not attach it again. `⌘R` asks a question again with its attachments.
- **Pictures go to the vision model, turn by turn.** Each picture rides the question it came with. When no vision model can take it (none chosen, or a cloud one without a key), the picture is read as text on this Mac instead, and the chip says "Sent as text (read on this Mac)".
- **Long attachments are cut to fit, and the thread says so.** Attachments get 60 % of what the model's window leaves. Older ones are cut first and then left out; the newest question's are cut last. The thread names the files: "Left out Budget.xlsx and 2 older messages to fit the context window". Before you send, the strip says where attachments go ("Sent to DeepSeek API", "Only on this Mac") or "Will be cut to fit …".
- **What is stored.** Chat history keeps only a reference to each attachment (name, kind, size, a content hash, and the file path or link), never its text and never a picture. The text stays in memory while the app runs (about 2 million characters in all, oldest first out). After you quit and reopen, an old attachment's chip reads "Not loaded" with Re-attach: the same file is read again, or the link fetched again, only when you choose it; a file that changed since is not taken in its place. Pictures read "Image not kept". Clear History also empties the attachment text in memory.
- **Chips on the question.** A sent question shows its attachments over its pill. Click one to open the file in Quick Look or the link in your browser.
- **Open in AI Chat and Continue in pi bring them along.** `⌘J` moves the chips waiting in Quick AI to the AI Chat window, and a file still being read keeps reading there. Continue in pi lists each attachment under its question and writes the text Quick Launch read into the hand-off file; pictures are named, never written.
- **Chat search finds attachment names.** The chat lists match a chat by the name of a file or link attached to it, not by its text.
- **Tests and proofs.** `AttachmentRequestComposerTests` (the block, escaping, order, the 60 % share, shrinking, stubs, names in the trim line), new `ContextBudgetTests` (a turn with an attachment is never dropped), `AttachmentFlowTests` (every Add Context row, paste, drop, a lone link, the send that waits, Escape, Backspace, follow-ups, `⌘R`, pictures, the OCR fallback, the trim line, Clear History, search, Not loaded and Re-attach), `AttachmentPrivacyTests` (no extracted text or pixels in the history JSON, the session store's bound, the cache switch off, no pasteboard writes), and new `PiHandoffTests` and `AIChatWindowTests`. Render proofs: `wpd-{thread-chips,trim-line,add-context}-{quick-ai,ai-chat}-{dark,light}.png`.

- **An old clipboard image no longer attaches itself after a relaunch.** Only an image copied while Quick Launch is running is offered, once.
- **Tests no longer touch your clipboard.** Copying a screenshot and the Translator's Copy and Paste now go through the app's own pasteboard seam, which is in memory under test. One test run used to replace the system clipboard with a test image.
## v1.4.1 — 2026-09-11

- **DeepSeek runs on `deepseek-flash`.** The DeepSeek API now lists only `deepseek-flash` (DeepSeek V4.1 Flash) and `deepseek-v4-pro`; `deepseek-v4-flash` and `deepseek-v4-flash-vision-exp` are aliases of the flash model. v1.4.0 moved Quick AI to the `deepseek-v4-flash` alias; this release uses the real id for text and for images (it reads them), the same id pi uses. Settings migrate at configuration version 24: the DeepSeek selection, the Quick AI default, the vision route, and any saved prompt on either alias move to `deepseek-flash`, and both aliases leave the provider's model list. Another explicit choice, such as `deepseek-v4-pro`, stays.

## v1.4.0 — 2026-09-11

- **Quick AI is Raycast's Quick AI surface.** Tab from root search now opens one fixed 750 × 475 surface in place of the launcher and sends the typed text in the same gesture (an empty field opens it empty); the Ask AI row and the Ask AI fallback command do the same. The surface is a header (back chevron, the conversation title over the model that will answer next), one scrolling thread (your turns as pills on the right, answers as plain prose on the left, a status line for web search or thinking, the question card when the model genuinely asks, Show more and Collapse on long messages), and a bottom composer row: the Add Context circle, a pill field whose right edge names what Return does (Ask, Paste Response, Copy Response, or Stop while streaming), and the `⌘K` square. There is no footer well on it. Escape stops a stream; otherwise it returns to root search with the thread kept, and a second Escape closes the window. `⌘J` is now Recent Chats inside the same window, one column, with `↑↓`, Return to open a chat in the thread, and Escape back; the split conversation view is gone. Every v1.3.0 shortcut keeps its meaning, and the model chooser, Add Context, the Transform chooser, and the `⌘K` palette float above the composer. The model can only ask clarifying questions when the new Quick AI setting **Let the model ask clarifying questions** is on (off by default), and its tool description no longer says "prefer this over guessing". `deepseek-v4-flash-vision-exp` is sunset for text: it ships turned off in Manage Models, a DeepSeek selection still on it moves to `deepseek-v4-flash` (the default text model), and it stays the image route. The build contract is `docs/quick-ai-raycast-surface-20260911.md`.

## v1.3.0 — 2026-09-11

- **Raycast Quick AI parity.** The overlay now matches Raycast's Quick AI surface on the behaviour it was missing, without changing what already worked. Every new control is operable with the keyboard alone and carries an accessibility label. The written target and the gap analysis behind it live in `docs/quick-ai-parity-20260911.md`.
- **Code blocks render as blocks.** A fenced block in an answer shows a header strip with the detected language on the left and Copy and a line-wrap toggle on the right. Long lines scroll sideways by default, exactly as Raycast does, and wrap only when toggled. Copy takes the code alone, with no fence markers, and confirms inline. The overlay and the conversation view share one renderer, so both draw the same block, and each message's controls carry unique identifiers so they cannot collide.
- **Collapsed messages.** A message over ten lines, or a comparably long single paragraph, now renders with its opening lines plus a **Show more** control, and a **Collapse** control once expanded, replacing the silent three-line clip. Shorter messages always show in full. `⌘⇧M` toggles the newest long message.
- **Add Context.** A control to the left of the composer, and typing `@`, open the same menu: Focused Window, Selected Text, Selected Area, and Entire Screen, reusing the existing capture paths. Attached context stays scoped to the message it is sent with, and opening the menu never disturbs a half-typed question.
- **Ask User Question.** When a request is ambiguous, the model can pause and ask a short multiple-choice question inline instead of guessing, and continues with the option you pick. The card lists two to five options with an optional line of detail each; `↑` and `↓` choose and Return answers, and the card stays in the thread afterwards as a record of what was asked and what you chose. It is always on, with no setting to disable it. A malformed question from the model falls back to answering normally rather than stalling the thread.
- **Return on a finished answer follows the Quick AI primary action**, and the footer hint now names what Return will actually do rather than always reading Paste back.
- **`⌘J` opens the thread.** The current conversation opens full height with the recent chat list beside it. History, model, and attachments carry over, and Escape returns to the overlay. It stays inside the overlay window; Quick Launch is still not a chat workspace.
- **Regenerate on another model, change model mid-thread.** `⇧⌘R` opens a keyboard model chooser and reruns the last answer on the model you pick, and **Change Model** is now a `⌘K` action with its own shortcut, switching the active model without regenerating. `⌘R` still regenerates on the same model. **Replace Selection** moved from `⇧⌘R` to `⇧⌘V` to make room, and pastes normally when no answer is on screen.
- **Manage models** (Settings › Models › Manage models) lists every configured model with its provider, Speed, Intelligence, and Context window, a switch to enable or disable it, a **Group by Provider** toggle, and a sort menu offering Brand, Alphabetically, Speed, Intelligence, and Context Window. Disabled models disappear from every model picker in the app. Metadata is curated for the ids this build ships and shown as Unknown for anything else rather than guessed.
- **Reasoning effort per model.** Where a model supports it, its row and the AI Commands editor offer an effort choice with the model default marked as such. The choice carries over between models that support it and resets when you switch to one that does not. It now reaches the wire: DeepSeek receives its thinking block alongside the effort, OpenAI-shaped endpoints and the local daemon receive the plain field, and a request with no effort set is byte-for-byte what it was before.
- **Quick AI settings** (Settings › General › Quick AI) collect the surface's own behaviour: which model the overlay defaults to, whether Return on a finished answer pastes into the previous app or copies, whether the Tab hint appears in search, and how long an idle thread may sit before a new question starts a fresh chat. The Start New Chat choices are 5, 10, 15, or 30 minutes, 1 hour, always, or never, and the old numeric timeout migrates onto the nearest choice.
- **Fallback Commands** (Settings › General) decide what unmatched search text runs on Return. Commands are added from the app's own catalogs, reordered by drag or with the keyboard, and removed with the minus button; Ask AI is the default. The search row's copy now names the command Return will actually run, and Tab still opens Quick AI no matter what heads the list.
- **Model pickers cannot offer a disabled model** any more, in the overlay's model menu or after a refresh.
- The conversation view renders markdown, including code blocks with their copy and wrap controls, instead of falling back to plain text.

- **Learning & Review** (Settings › General) brings the two halves of how Quick Launch learns from you into one card: the existing "Learn from my choices" ranking toggle and its Forget button, beside a new local interaction journal. The journal records *outcomes* at the points they already happen — a chosen launcher row, a query typed and dropped, a retry of that same query inside ten minutes, an action or AI failure, an AI cancellation, a completed or stopped command action, and a global hotkey run — as a bounded, owner-only `interaction-journal.json`: 2 000 events and 30 days by default, both adjustable, `0600`, atomic writes. A row stores a sanitized item identifier, a short category code, and a *keyed* digest of the folded query: HMAC-SHA256 under a random 32-byte key generated on first use and stored owner-only as `interaction-journal-key` (re-checked to `0600` on every load). Repeats still correlate on this Mac, and the digest cannot be recomputed or brute-forced without that file. The query text, and every clipboard, snippet, chat, selection, file, and AI answer value, are never written; only a coarse size band (`1-3`, `8-15`, `32+`) is kept, never an exact character count, and *every* typed text is digested — including a question submitted through the Ask AI row, whose id is the fixed `askAI:ask`. A typed web address is digested too: the launcher's own row identity for it is a stable keyless FNV-1a content hash, which is irreversible in practice but not cryptographic, so the journal re-keys that id under its own HMAC key. The digest is one-way but not a secret store: a short query remains guessable by brute force from the digest plus the key file. A journal file from the first build of this feature migrates in place: rows keep their kind, scope, identifier, detail, time, and marker, the exact length becomes a band, unknown event kinds survive as an unknown row, and the retired keyless digest plus any verbatim identifier are dropped from disk on load. A duplicate of the newest row inside two seconds (the screenshot path learns twice for one Return) collapses to one event, and an abandoned query repeated inside ten minutes is filed as a retry rather than a second abandonment. A submitted request that then fails or is cancelled is never also filed as an abandoned search. Escape now genuinely terminates a running command action through `ProcessRunner`'s cancellation path, so late output cannot reappear, and only a cancellation that really happened is recorded. The card shows event count, file size, the last event time, and how many rows are marked; the last six rows each carry a **Mark wrong** / **Unmark** button — an explicit, reversible marker that is never inferred and never fed into ranking — and **Export…** writes JSON Lines or Markdown through a normal save panel, beside **Reveal in Finder** and **Clear journal**. Turning the journal off stops new recording and says so; events already kept stay, remain exportable and clearable, and still age out. Every clamped retention or cap value renders in its picker, with the current value added when it is not one of the presets. Ranking itself is untouched: the Quicksilver-style exact/related mnemonic plus decayed frecency in `LauncherUsageStore` still works exactly as before, and no journal signal — abandoned searches, failures, or the wrong-choice marker — reaches the ranker. The README's "No telemetry" line is replaced with the accurate claim: no analytics, no telemetry, one bounded local review log that never leaves the Mac.
- Type to Click (`⌃⌥C` by default) now puts gold badges with actual control names over every visible clickable target, without arbitrary generated hint codes. Typing a visible control name, Accessibility role (`button`, `btn`, `field`), or active-app menu path (`File Save As`, `View Sidebar`) fuzzy-filters that map and visibly selects the best result. Return pulses the selected badge and acts. The new **After Return** setting chooses between **Stay open and rescan** for chained steps (the default) and **Dismiss after one action**. Arrow keys, Tab/Shift-Tab, and Control-N/P change selection; on visible controls, Control-Return right-clicks while Command/Shift/Option-Return preserve click modifiers. Menu commands always use their native activation, and frameless closed-menu matches show their selection in the status pill. Input and Return are buffered while the bounded background Accessibility scan or click pulse finishes, stale trees refresh before acting, Command-R refreshes manually, scrolling and display changes reindex, and targets are revalidated before use. Native Press/Show Menu/Confirm/focus actions are preferred for controls and closed-menu commands; visible top-row menus and poor browser or Electron controls use a guarded coordinate click. The visible Apple, application, File, Edit, View, Window, Help, and other top-row menu items are searchable and can be opened directly; once open, their dropdown commands receive compact row-aligned badges above the native menu layer and join the fuzzy target map; the status pill moves to the bottom so it cannot cover those commands. A bounded follow-up rescan catches apps that publish fresh menu geometry late, so the opened dropdown becomes the reliable next-step map. Commands inside closed menus remain searchable by their full path, while pathological Bookmarks and Recent Items branches are skipped. In continuous mode the overlay stays open across actions until a physical click, Esc, or its shortcut toggle; uses one correctly scaled panel per display, including stacked mixed-scale layouts with negative origins; and explains permission, empty, truncated, stale, and failed-action states. Its one canonical hotkey is editable or removable both from Settings and from the command's normal `⌘K` → **Set Hotkey** action.
- Escape now reliably closes the top `⌘K` action layer, including item-action search fields and edit/alias/hotkey forms that previously swallowed the key. A form returns to its action list first; the next Escape closes the list.
- Markdown lists render properly: the bullet or number sits on the same line as its text (it used to sit alone with a blank line before the text), items are single-spaced with a little air between them, wrapped lines hang under the text instead of the bullet, nested items keep their own indent, and blockquotes follow their intro without a blank gap. Streaming answers use the same layout as they arrive.
- Quick AI answers no longer cut off. The window height is measured from the markdown actually rendered (headings, code blocks, wrapped lines) instead of guessed from character counts, the answer body shows a scroll bar when it is longer than the capped window, and streaming follows the newest text so it appears at the bottom edge instead of below it. The answer cap grows to 640pt and an AI thread widens the panel to 800pt so answers read like a document. Earlier turns in a follow-up thread line up with the question row and the answer below them.
- The panel can no longer reopen half off the screen: showing the overlay clamps the window inside the visible frame, so a tall retained answer reopens fully on screen instead of hanging past the bottom edge. Re-centering also uses the panel's real current width.
- Chat history is reachable from an answer: **Browse Chat History** (`⌘H`, also in `⌘K`) opens the Quick AI Chats catalog with every saved chat; Return continues one, Backspace returns to the root. The catalog itself, the ⋯ menu's Recent AI Chats, and `⌘[`/`⌘]` browsing are unchanged.
- `⌘K` offers the attach commands everywhere: Attach Latest Screenshot, Send Focused Window / Screen / Screen Area to AI, and Send Selected Text to AI are palette rows at the root and on an answer, filterable like any action, and running one keeps the half-typed question. The commands carry their proper icons in every list.
- Colors catalog and a screen colour picker, after Raycast's Color Picker. **Pick Color from Screen** opens AppKit's own magnified loupe over every display, and the pixel you click is copied in the notation set in Settings › Clipboard & Capture (Hex, RGB, HSL, or HSB). The panel does not come back: pick, copy, done. **Pick Color and Paste** sends it to the app behind the panel as well. Each pick is kept in a local, bounded, owner-only history (`color-history.json`, numbers only, no pixels) that appears as the Colors catalog: a swatch preview beside the list with Hex, RGB, HSL, HSB, the nearest colour name, and when it was picked. `⌘1`…`⌘4` copy the other notations, `⌘↩` copies, Return pastes, `⌘⇧P` pins, `⌘⇧N` saves a snippet, `⌃X` deletes. Colours are searchable by name and by any notation ("steel", "rgb(74"). The picker needs no screen recording permission and stores no image.
- Text from Screen gains **Paste Text from Screen Area** beside the existing copy command, and a line-break preference: on keeps the layout Vision found (code, lists), off joins the lines into one paragraph (prose).
- Emoji & Symbols takes a skin tone (Settings › Clipboard & Capture). It applies to every emoji with a modifier base, replaces an existing tone rather than doubling it, leaves symbols and flags alone, and keeps item identifiers stable so pins and Frequently Used survive the change.
- Settings tab "Clipboard & Links" is now "Clipboard & Capture" and holds the Colors, Emoji & Symbols, and Text from Screen sections.
- Launcher lists show one row per catalog plus three, so two favourites, Ask AI, and every catalog root still fit as catalogs are added.

- Snippets and Quicklinks get the Clipboard History preview: the selected row opens the two-pane layout and shows what the item actually holds. A snippet shows its full text (scrolling when long) with Characters, Words, Lines, and Source; a quick link shows its title and target URL with Type (Link or Smart Link), Site, Characters, and whether it needs input. Pinned items say so. Nothing new is stored: the pane reads the live catalog value.
- Screen History is one local catalog with debounced FTS search across the owned SQLite store and the closed Coast database. Rows keep a stable order and show the matched text, time, application, context, and an Owned or Coast source cue. The selected row uses the standard two-pane preview. Return opens the moment; Command-Y opens its local timeline; Command-Return copies the recognized text; Command-K offers Open moment, Show timeline, Copy text, Show in Finder when a local file exists, and Save to Vault. Search parses `app:`, `site:`, `after:`, `before:`, today, and yesterday. Future-screen questions refuse and current-project questions point to Vault Search without calling it. Legacy search is independent of capture. This search-only beta hard-locks owned capture in Settings, bootstrap, configuration, and commands. The latent capture path requires FileVault and visible consent, refuses all browsers plus protected apps and sessions before pixels, and forces a stateful menu-bar control while active. Editable application and domain exclusions also filter local search and legacy migration.
- Vault Search is a first-class catalog beside web search and Ask AI. Its four items are Current Project, Reconcile Changes, Project History, and Across Projects. Every mode calls the VPS over the existing SSH connection, sends the query on stdin, and renders a compact cited answer in the normal answer surface. Current and reconciliation combine project state, tasks, decisions, email, meetings, Slack, and project files; history retrieves explicit archived versions; portfolio searches current project state. Ambiguous scope shows project choices, future questions refuse before retrieval, and typed follow-ups stay on Vault Search instead of switching to the selected AI model. The structured route makes one product call and no model-provider request.
- Quick AI reads web pages: a prompt that contains an http(s) URL fetches the page with a direct URLSession and extracts readable text locally (up to 12k characters), and attaches it to the question as bounded untrusted context, so asking about a link gets an answer from the live page instead of "I cannot access external websites". Up to two URLs per prompt; a page that fails to read submits with a visible note instead of aborting.
- Chat browsing direction fixed: `⌘[` (Previous Chat) now steps backwards in time from the newest chat and `⌘]` (Next Chat) steps forward again; with no chat open either direction lands on the most recent chat instead of wrapping to the oldest.
- Folders open instantly: Return on Desktop (`dk`), Downloads, or any folder used to run an osascript that fronts a matching Finder window, and that Apple Event exchange could hang for a very long time (measured at 107 seconds once). It now uses the native `NSWorkspace` open directly, so the folder appears in Finder immediately; the front-the-existing-window nicety is gone.
- The Screenshots catalog is a pure file list, newest first with pins floated, so the latest capture is the first row. The capture and Screen Awareness commands (Send Focused Window / Screen / Screen Area to AI, Attach Latest Screenshot, Paste Latest Screenshot) are no longer inline rows; they appear in every ⌘K pane inside the catalog as searchable rows without shortcuts, stay searchable from the root, and keep their overlay shortcuts (`⌘⇧S`, `⌘⇧D`). Attach Latest Screenshot now fills in the Screen Awareness attachment card like its sibling captures.
- Screenshots search forgives plurals (`screenshots` now matches what `screenshot` did; short words like `lens` keep their exact form) and date words work anywhere in the query (`acme today`, `meeting 7d`, `2026-08-11 report`); conflicting date words degrade to no date filter. The catalog and its OCR index cover the newest 400 captures (was 240). The Screenshots root badge counts real files: the folder is scanned in the background at launch and whenever the overlay appears, and entering the catalog within two seconds of a scan skips the re-read, so entry is instant. Thumbnail memory is byte-budgeted (~64 MB), OCR text hits surface without waiting for another keystroke, and Paste Latest Screenshot understands every filename prefix the catalog lists (CleanShot included).
- Clipboard History paste repaired: Return could report success while nothing landed in the previous app. The text now goes to the clipboard before pasting, the accessibility insertion is verified by reading the field back (some apps accept it and silently drop it) with a synthesised Command-V as fallback, and a missing or quit captured target is re-resolved from the window stack so paste lands in the app behind the overlay. Pasted content stays on the clipboard instead of being restored away.
- Screen Awareness reads Finder like Raycast does: file paths highlighted in the front Finder window join the attachment card ("Files") and the model preamble, bounded to 20 files.
- The Return rule is now explicit: Return runs the highlighted row, and **Ask AI** is a row like any other. One word keeps the launcher first (`weather` opens Weather); two or more words, a question mark, or a leading verb (`what`, `write`, `fix`…) put Ask AI first; an exact name, a title prefix, a whole phrase inside a title, an alias, or a learned abbreviation still wins. Ask AI can be pinned, aliased, given a global hotkey, and it learns from use like every other row; it sits first on the empty root. `⇥` (Tab) switches whatever you typed to the AI from any search (Raycast's "Tab to Ask AI"); a `/alias` match still completes first.
- Answers as you type: math, unit conversions (`12 km in miles`, `72f to c`, `5 gb in mb`), date arithmetic (`3 days from now`, `next friday`, `days until 2026-12-25`), and city times (`time in london`) appear as the top row. Return copies, `⌘↩` pastes. All local, no model.
- Typed web addresses (`apple.com/iphone`, `localhost:3000`) get an Open row that uses the Quick Link browser.
- Folders catalog: Home, Desktop, Documents, Downloads, Applications, Pictures, Movies, Music, Public, Library, iCloud Drive, plus folders you add in Settings › Items (Add › Add Folder…). Return opens the folder in Finder, or fronts the Finder window that already shows it; `⌘↩` reveals it; `⌘⇧C` copies the path; alias, hotkey, and pin work as everywhere. `dl` opens Downloads and `dk` the Desktop from the first run.
- Settings › Items › Add › Add App… registers an `.app` that lives outside the Applications folders. Apps installed while Quick Launch runs now appear without a relaunch (the Applications folders are checked on each open), and apps answer to the alternate names Spotlight knows (`System Preferences` finds System Settings).
- `⌘K` on a running app: Hide (`⌘⌥H`), Quit (`⌘⇧Q`), Relaunch (`⌘⇧R`), Force Quit (`⌘⌥Q`); the primary action reads Switch To.
- Commands: Quick toggles (Toggle Dark Mode, Lock Screen, Empty Trash, Eject All Disks, Toggle Hidden Files, Toggle Desktop Icons, Sleep Display, Start Screen Saver), 45 System Settings panes (`bluetooth`, `privacy accessibility`…), Copy Text from Screen Area (on-device OCR straight to the clipboard), Paste as Plain Text, and Clean Link on Clipboard. `⌘⇧U` Copy Clean Link appears on clipboard entries and Quick Links that carry `utm_` or other tracking parameters. Toggles run `osascript`/`defaults` with fixed argument arrays, no shell; the first use of dark mode, Empty Trash, or Eject asks for Automation access.
- Performance: streamed tokens are published at most every 33 ms and the answer is re-rendered only when its text changes (was: a full Markdown parse and text re-layout per token); the clipboard image is decoded once per pasteboard change instead of on every open; app icons are cached and warmed after launch; Clipboard History writes its file off the main thread.

- Pin to Top (`⌘⇧P`, also in `⌘K`) now works on snippets, Quick Links, and screenshots, not only clipboard entries and chats. Pinned items sit at the top of their catalog above learned favourites, carry a small pin mark on the row, and rank ahead of unpinned matches when you type. The pin is stored with the item's alias and hotkey record and is dropped when the item is deleted or trashed.
- Translator window, after the Tuna Companion translator: its own panel on `⇧⌘T` (configurable in Settings › General), source above and translation below, retranslates as you type, opens with the selected text, direction from the text (CJK → English, otherwise the last target), `⌘P` target picker, `⌘S` swap that round-trips, `⌘↩` copy, `⇧⌘↩` paste back, `⇧⌘V` clipboard as source, pinyin under Chinese, copy or paste queued while a translation is still arriving. Committed translations are stored locally (500, 0600). The in-launcher Translate mode is gone; the Translate item opens the window.
- Window management rebuilt for accuracy: the window that is actually on top is resized (matched against the on-screen window list, not the app's "focused" window), `AXEnhancedUserInterface` is switched off during the change so Chromium and Electron apps (Helium, Slack, VS Code) resize correctly, size is set before and after position, the display is chosen by overlap, and the result is verified. Raycast's full command set is in: Maximize Height/Width, Reasonable Size, Center (keeps size), Center Half, Quarters, Sixths, Make Smaller/Larger, Move to edges, Restore, Toggle Fullscreen. Left and Right Half cycle on repeat.
- Streaming shows a subtle three-dot thinking indicator instead of a white stop square; Escape still stops.
- Answers get up to 560 px and earlier turns 240 px; the panel shifts up rather than running off the bottom of the display.
- Backspace on an empty field is now intercepted at the panel's `sendEvent`, so it pops a layer (attachment, answer, mode, catalog) even though the text field's editor swallows the key.
- Screenshots: Return on a file pastes the image into the previous app; `⌘⇧↩` attaches it to the question instead. Several screenshots can be attached to one question; Backspace removes the newest.
- Quick AI, after Raycast's Quick AI: Return on an answer pastes it back, typing follows up, earlier turns stay visible above the latest answer, `⌘N` starts a new chat, `⌘R` regenerates, `⌘[`/`⌘]` or `↑↓` browse recent chats. New Quick AI Chats catalog with Continue, Copy Last Answer, Rename (`⌘E`), Pin (`⌘⇧P`, pinned chats never expire), Delete (`⌃X`).
- Screenshots: on-device OCR (Vision, en/zh) indexes the text inside every screenshot into one local JSON file, so `acme` finds the invoice; matches from image text are marked. A preview pane beside the list shows the image, dimensions, size, date, and the recognized text. New actions: Paste Image to the previous app, and a Paste Latest Screenshot command.
- Emoji & Symbols is a 9-column grid with Frequently Used first; arrows move the highlight.
- Screen Awareness: Send Focused Window to AI attaches a screenshot plus the app name, window title, selected text, focused field, readable text, and page URL, read through Accessibility; Send Screen, Send Screen Area (drag a rectangle), and Send Selected Text cover the rest. A double tap of the right ⌘ key triggers it from anywhere (Settings › General). The attachment card lists what was included; the model gets the image plus a bounded text preamble.
- Clipboard History also shows a preview pane with character and word counts.
- Rebuilt Settings: a top tab strip instead of the system tab view that overflowed into a "»" menu, a wider window, `⌘1`…`⌘6` to switch tabs, and one Items table (apps, snippets, quick links, windows, commands) with alias and hotkey editable in place, Raycast-style.
- Answer state: while an answer is on screen the launcher rows are hidden, the question shows above the answer, and copy / paste back / save as snippet / search are keys (`⌘⇧C`, `⌘↩`, `⌘⇧N`, `⌘⇧W`) and `⌘K` actions instead of buttons. Backspace on an empty field pops back to the root.
- Clipboard History: `⌘⇧P` pins an entry to the top (pinned entries never expire), `⌘⇧N` saves it as a snippet, `⌘⇧L` saves a URL as a Quick Link. Both open the new item's editor.
- Quick Links open in the browser chosen in Settings › Clipboard & Links, or the system default.
- Screenshots catalog: capture commands first, then the saved files newest first (macOS and CleanShot names), with the Companion's date words (`today`, `yesterday`, `7d`, `last 30 days`, `2026-08-11`) and actions: Attach `↩`, Copy Image `⌘↩`, Quick Look `⌘Y`, Reveal `⌘⇧R`, Copy Path `⌘⇧C`, Trash `⌃X`.
- Translate as a mode: the Translate item (or `tr`) captures typing, arrives pre-filled with the selected text, `⇥` flips the direction, Return translates; the text shows above the translation.
- Caffeinate catalog with native power assertions (no child process): toggle, Caffeinate Until… (`17:30`, `5:30pm`, `90m`, `2h`), presets, Agent Watch, Status. Agent Watch reads the hook files Claude Code and Codex write (Quick Launch's folder and the Tuna Companion folder), holds sleep while a turn is running, pauses at 20% on battery, and restores intent after a relaunch. `scripts/quick-launch-agent-event` is the hook command.
- Launcher lists show up to nine rows so favourites and all seven catalogs fit.
- Added the Emoji & Symbols catalog (1 594 entries generated from Unicode 16 names with hand-written search words for the common ones): emoji, flags, arrows, math, currency, punctuation, and key-cap symbols. Paste with Return, copy with `⌘↩`.
- Added `⇧↩` translate: Chinese, Japanese, or Korean input goes to English, everything else to Simplified Chinese, through the `translate` and new `zh` saved prompts. The footer shows the direction before you press it.
- Added timed Caffeinate commands (30 minutes, 1, 2, 4 hours) that switch off by themselves, and "Attach Latest Screenshot", which attaches the newest file from the macOS screenshots folder.
- Launcher lists show up to seven rows so two learned favourites fit above the five catalog roots.
- Replaced the `⌘K` button rows with a Raycast-style action list: every action shows its shortcut, the list is searchable, and the same keys work without opening it (`⌘↩` secondary, `⌘⇧↩` copy and paste, `⌘E` edit, `⌘⇧A` alias, `⌘⇧H` hotkey, `⌃X` delete with a confirm step, `⌘⇧C` copy path for apps). Clipboard entries can be deleted one by one.
- The panel now opens with its input row on the display's centre line instead of a third of the way down.
- DeepSeek `deepseek-v4-flash-vision-exp` is the default model for text and screenshots. Settings still on the old defaults move over once; explicit choices stay.
- Removed the Apple on-device provider, the `apfel` helper process, the `ApfelServerKit` dependency, and MCP server configuration. Apple Intelligence is not available to this project. Old settings load unchanged; a stale Apple selection falls back to DeepSeek. `ApfelQuickService` is now `OpenAICompatibleService`. The package has one dependency (`swift-markdown`); `swift-testing` comes from the toolchain.
- Faster open: removed the 90 ms fade-in, moved the selected-text Accessibility read off the hotkey path (it is read only when an action needs it), and cached the ranking pass so the list, footer, and panel sizing share one computation per keystroke.
- Added screenshot attachments: "Screenshot of Previous App" and "Screenshot of This Display" are launcher commands with optional aliases and global hotkeys, and `⌘⇧S` / `⌘⇧D` attach one inside the open overlay. Captures use ScreenCaptureKit, stay in memory, exclude the overlay itself, and are capped at 2 560 px on the long edge. Backspace on an empty field removes the attachment.
- Added a Vision model setting (Settings › Models). Attached screenshots go only to that model; the local MLX server stays the default, and DeepSeek's `deepseek-v4-flash-vision-exp` is available once you choose it. Follow-up questions in the same thread keep the screenshot in memory; history never stores it.
- Added result actions to the `⌘K` palette: Save Result as Snippet (opens the new snippet's editor), Search the Web for Result, Copy Result, Paste Result Back.
- Snippet creation writes to the existing snippet store with the same timestamped backup as edits.
- Added launcher learning: the typed abbreviation and the item you chose are remembered per catalog, so that abbreviation ranks the item first next time; a decayed use count orders the rest, and the two most-used items appear above the catalog roots on an empty search. Stored locally in `launcher-usage.json`, with a toggle and a Forget button in Settings › General.
- Merged apps, commands, snippets, quick links, and catalog roots into one ranked root search.
- Restyled the overlay: monochrome tokens, blur material with a dark tint, hairline border, inset rounded selection, key-cap hotkey badges on rows, and a footer that shows the keys that work right now. Dark is the default appearance; an explicit light choice is kept.
- Escape now closes the overlay from anywhere (a ⌘K pane closes first, a running stream stops first). Backspace on an empty field returns to the root, and the next open always starts at the root. Opening Settings hides the launcher.
- Added window layouts Maximize, Almost Maximize, Center, Left Two Thirds, Right Two Thirds, and commands to move the window to the next or previous display.
- Replaced the app icon with a black tile and a white bolt. The menu-bar bolt is unchanged.
- Fixed HTTP 401 on model refresh and cloud requests: provider keys saved by earlier `apfel-quick` builds lived under the old Keychain service name. Keys are now read from the legacy service and migrated forward, and refresh errors say what to do.

- Added snippet Edit and guarded Delete commands to the keyboard-navigable `Command+K` pane; changes update Tuna's existing Custom Items store with a safety backup.
- Added empty-Backspace navigation from catalogues to the launcher root and a 15-second inactive catalogue reset.
- Added ephemeral clipboard screenshot attachments, automatically routed to the local MLX vision server without persisting image data in settings or history.
- Improved snippet pasting by targeting the topmost external window directly behind Quick Launch.
- Added a fully keyboard-navigable `Command+K` snippet action pane with Paste, Copy, and Copy & Paste.
- Fixed snippet Return pasting by dismissing the overlay before target-app activation and waiting for the previous app to become frontmost.
- Added previous-window layouts for left/right/top/bottom halves, all thirds, and all fourths, searchable by name with editable aliases and global hotkeys.
- Added a persistent native Caffeinate toggle in Commands and the menu-bar context menu; it is enabled by default for this migration.
- Kept local builds on one stable designated requirement so Accessibility approval survives rebuilds, and prevented generated build bundles from appearing as duplicate apps in Spotlight.

## v1.1.0 — 2026-08-21

- Added keyboard-first Snippets and Quick Links that read the existing Tuna stores live without copying private values into Quick Launch settings.
- Added optional, local, deduplicated, bounded text Clipboard History. `Command+Shift+V` opens it globally, arrows navigate, Return pastes to the previous app, and `Command+C` copies the selected item.
- Added a Catalogs settings tab for Tuna reload, item aliases, item hotkeys, clipboard retention, shortcut configuration, and clearing history.
- Added `/System/Library/CoreServices` to app discovery so Finder appears in search and can have an alias or global hotkey.
- Extended `Command+K` item actions and global hotkey registration across apps, snippets, and Quick Links.
- Moved result Paste Back to `Command+Return` so it does not conflict with Clipboard History.
- Added deterministic parsing, persistence, workflow, Finder, and interface regression tests.

## v1.0.13 — 2026-08-21

- Routed `Command+,`, the menu-bar item, and the overlay action to the real settings interface.
- Added a small semantic design-token layer for color, type, spacing, radii, control height, and motion.
- Made Copy and Paste Back visible 44-point controls with `Command+Shift+C` and `Command+Shift+V` shortcuts.
- Added an in-context button for opening Accessibility settings. Local ad-hoc builds now use a stable designated requirement so one fresh approval can persist across rebuilds.
- Removed automatic provider startup, model refresh, and update checks. Network and model work now begins only after an explicit action.
- Renamed the history clear-row label and tightened long-name, dark-mode, focus, and Reduced Motion handling.
- Added per-app aliases and global hotkeys. `Command+K` on a highlighted app opens its action pane, and Settings has one Apps editor for the same configuration.
- Fixed menu-bar clicks on a secondary display being dismissed as outside clicks.

- Kept the last result or draft for an adjustable 10-second quick-reopen window. Added an on-demand conversation transcript plus visible Copy and Paste Back actions under each completed reply.
- Added a 90 ms reduce-motion-aware open fade and placed the panel on the display containing the mouse pointer.
- Stopped automatic model discovery from running `lms`, which could launch a roughly 500 MB LM Studio service. Discovery now scans the model folder directly.
- Main launcher hotkey conflicts now show a settings error instead of failing silently.
- Added a cached fuzzy application launcher. Typing narrows visible app rows; arrow keys move selection and Return opens the selected app without an AI call.
- Added direct web retrieval for `/search` and common time-sensitive questions. The selected model receives five bounded, explicitly untrusted result snippets and writes the cited answer.
- Added performance gates for cached app matching. Quick search no longer fetches full pages, and slow search answers fall back to linked results.
- Reduced the input toolbar to Send and one menu for Quick Actions, model choice, history, and settings.
- Answer common date, time, day, and time-zone questions locally without an AI provider.

- Fixed the global hot key silently doing nothing without Input Monitoring permission. The app now registers its configurable shortcut through the native Carbon hot-key API, so the default `Option+Space` works without keyboard-monitoring access.
- Added selected-text quick actions through macOS Accessibility. Actions can show their result in the overlay or replace the selected text, with a copy fallback when replacement is unavailable.
- Added a keyboard-first `Command-K` action picker, fuzzy action search, and fuzzy slash aliases. `/eml` can find `/email`; Tab completes and Return runs the best match.
- Each action now has an editable name, prompt, alias, output behavior, provider, model, and optional global hotkey. Duplicate shortcuts are reported and not registered.
- Added `Control+Option+S` as the default Summarize shortcut.
- The follow-up input regains focus as soon as a response finishes.
- Made the overlay model control icon-only. The active model remains visible inside the menu and in its hover label.

## v1.0.8 — 2026-04-28

Fix: response text was unreadable in dark mode (issues #20, #23).

`MarkdownRenderer` was emitting attributed-string runs without `.foregroundColor`, so `NSTextView` fell back to a static text colour and rendered the response as black-on-dark. The fix sets `.foregroundColor: NSColor.labelColor` on every run — text, code blocks, headings, inline code, and the inter-paragraph newline runs. `labelColor` is a dynamic system colour that resolves per appearance, so the response now adapts in Light, Dark, and Auto.

- 32 markdown-renderer tests, including a new `testEveryGlyphCarriesLabelColor` that walks every character of a multi-paragraph render and asserts each carries `labelColor` (catches missed paths that single-range tests skip).
- No behaviour changes outside the renderer. Settings → Appearance → System / Light / Dark picker is unchanged.

## v1.0.7 — 2026-04-23

Removed the voice-input feature.

v1.0.5 and v1.0.6 shipped a microphone button backed by the `ohr` CLI. On installed, signed, notarized builds it never actually transcribed live microphone input — not once. Three successive patches (in-process `AVCaptureDevice.requestAccess`, audio-input entitlement, single-line entitlement XML for the AMFI kernel parser) each fixed a visible layer without fixing the end-to-end path. Rather than keep patching a subprocess architecture that fights macOS TCC + Hardened Runtime at every turn, the feature is removed in full.

- Mic button, Voice settings tab, `ohr` subprocess wrapper, microphone permission shim, voice fixture + tests — all deleted.
- `NSMicrophoneUsageDescription` removed from Info.plist.
- `com.apple.security.device.audio-input` removed from entitlements.
- Bundled `ohr` helper removed from the build script; releases no longer carry it.
- Full post-mortem kept at `docs/learnings/voice-input-ohr.md` so the next attempt at voice input doesn't repeat these mistakes. Recommendation: use Apple's in-process `Speech` framework, not a spawned CLI.

258 tests green.

## v1.0.0 — 2026-04-11

First public release.

- Global hotkey overlay (default: Ctrl+Space)
- Streaming AI replies via apfel, token by token
- Auto-copy result to clipboard (configurable)
- Local math calculator — expressions like `54,34*6-(435353)` compute instantly, no AI round-trip
- European decimal comma support
- Menu bar icon (optional)
- Launch at login (default on)
- In-app update checks via GitHub Releases
- First-run welcome overlay
- 168 tests, TDD-first
- MIT license
