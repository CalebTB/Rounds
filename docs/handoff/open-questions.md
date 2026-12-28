# Open questions

Questions for Caleb that earlier sprints left open, newest sprint first. Part of the hand-off: `/handoff` adds a sprint's new ones at the top and takes out the ones Caleb has answered.

From Photos piece 2 (each is in `docs/sprints/photos-2.md` and its part notes):

- **Staging setup before the phone steps** (`docs/sprints/photos-2-phone-steps.md`, "Before you start"): the test switch on, the Vault secrets for pushes, a build that calls itself 2.0.0 or later so the push comes, and an event the day before.
- **See all on the ask's card leaves the chat,** and Back goes to the tab (A10). The chat covers the tabs, and a tab's page can't be put on top of it, so staying in the chat needs a way to open the photos over it. Keep it, or build that? The default most worth your look.
- **The other defaults, A1 to A13, B1 to B10, C3 to C17, G4, J1 to J4 and the close's Z1 to Z5,** wait on Caleb. The ones a person sees: "last night" only for an event from 5 PM, otherwise "yesterday" (A1); the push goes to who was Going (A2); no push below 2.0.0 (A3); when Rounds+ ends, events already over keep their month (A6); the cards can't be held or replied to (A7); one photo is enough for a collage (B2), placed in the order picked (B3), always in light colors (B4), with square corners when shared (B6); closing the collage drops the picks (B9); a group whose Rounds+ ended can still change its covers (C3); Last weekend shows for seven days, and only while something is coming up (C5); On now lasts until the event's day is over (C6); only the host has a More on a past event (C7); no cover while the day is being picked (C8); on the edit form a cover changes at once and Cancel doesn't undo it (C11); a cover made from the album shows a toast instead of flying (C13); a circle's Coming up has the small cover (C16); Home and Events wait three seconds at most for covers (Z1); a guest from outside the group isn't asked for photos (Z5). Keep them?
- **A guest from outside the group reads "7 days"** in a Rounds+ group's event chat that is kept 30, and after day 7 can read that it was cleared while it is still there. Let the server tell a guest how long the chat is kept? It takes a small migration.
- **A photo added from the chat's card that fails** says so only on the event's Photos page. Say it on the card too? It needs a board.
- **The app differs from its boards** in five small ways (`docs/sprints/photos-2-join.md`, "Where the app differs from its boards"): the past event's line about the chat, the date line on an event's own day, Photos' count while a cover goes up, long lines cut beside a small cover, and the chat's Back. Change the app, or let the boards become its screenshots?

From Search piece 1 (each is in `docs/sprints/search-1.md` and its part notes):

- **Staging setup before the phone steps** (`docs/sprints/search-1-phone-steps.md`, "Before you start"): the test switch on, and one line of SQL that adds 2,900 old crew messages, since staging holds only a few. It sends nobody a notification, and a line at the end takes them away.
- **The defaults A1 to A14, A2-1 to A2-5, B1 to B19, C1 to C16 and the close's Z1 to Z8** wait on Caleb. The ones a person sees: "cafe" doesn't find "café", and a typo finds nothing (A2); an event's notes and a poll's question aren't searched (A3); a cancelled event is found (A5); 20 of each at most, with no next page (A8); the search goes 300 ms after the last letter (B1); a year shows only for an earlier year (B3); someone who left reads "Someone" (B5); a place with no address has no Directions (B7); at large text Cancel sits over the field and the Cancelled chip under the words (B10); search closes by itself when Rounds+ ends (B15); an old stretch marks nothing read until you are back at the newest (C4); sending from one goes to today (C5); day lines in the chat read "Jul 19" (C10). Keep them?
- **The "isn't there anymore" toast** carries the app's check, where the board draws a speech bubble (C7; the close's review). A check beside bad news reads a little odd. Give the shared toast a choice of picture, or redraw the board?
- **While an old stretch of a chat is open, nothing says a new message came:** no banner, since that chat is on screen, and no mark on the arrow. Put a dot or a count on the arrow? It needs a board.
- **A message sent from an old stretch with no connection,** in a chat this phone has never opened at its newest, isn't shown until the chat can be read. It is kept and goes out by itself. Show it at once, or leave it?
- **Anyone signed in can ask whether a group has Rounds+** if they know its id (`group_has_plus`, from `plus-1` A, on purpose; every access audit since has named it). It gives a yes or no and nothing else. Leave it, or answer only the group's members, in a later migration?

From Hidden piece 1 (each is in `docs/sprints/hidden-1.md`):

- **The defaults H1 to H4** wait on Caleb. The ones a person sees: the icon picker leaves by itself only once the server says Rounds+ ended (H1), and taking away the last photo in a group whose Rounds+ ended takes the event's Photos page with it (H3). Keep them?
- **A photo that failed because Rounds+ ended can lose its message:** on an event with no other photo, the Photos page goes at the next refresh, and "Rounds+ has ended for this group." with it. Keep the page while a failed photo waits on it? `photos-2` B and C have the two files it needs.
- **Two bits of code have no caller left:** the padlock icon (`AppIcons.lock`) and `AppIconChoice.withPlus`. Remove them with `/prune`?

From Raised limits piece 1 (each is in `docs/sprints/limits-1.md` and its part notes):

- **Staging setup before the phone steps** (`docs/sprints/limits-1-phone-steps.md`, "Before you start"): the test switch on; three crew messages moved back 400 days with one line of SQL, so there is something to keep and to lock; and `'lapsed'`, never `'off'`, on the group that holds them, since a group that never had Rounds+ has its year-old messages cleared that night.
- **The defaults A1 to A8, G1 to G10, B1 to B15, C1 to C17, J1 to J4 and the close's Z1 to Z8** wait on Caleb. The ones a person sees: one Rounds+ group gives you 30 wishlist links everywhere (A1); Secret Santa's lists stay at 10 (A2); the warning line comes with no notification (A5); a single emoji's badge shows no "1", where the boards draw one (B4); Who reacted keeps its shipped look (B5); tapping your lit emoji takes it back and closes the menu (B6); the emoji is given as its flight lands, a third of a second after the tap (B9); in an event's chat the seventh spot can come in a frame after the six on the first hold (B13); New poll's title and Send poll stay put (C2); the wishlist folds to nine links and Add (C4), and Show fewer is abrupt (C5); if Rounds+ ends with more than five days offered, Send is off until back to five (C7); date tiles on the ten-day screens show the weekday this week and the month after, where the boards draw weekdays on all ten (C11); a kept chat opened offline says "Messages are kept" from what the phone remembers (C16); from another group's crew chat the locked line closes the chat (J1); going offline with the emoji keyboard open puts it away (Z2). Keep them?
- **New poll after Rounds+ ends with more than six choices filled in** (the close's review): Send stays on, the server refuses, and the sheet says only "Check the choices and try again." Add a plain line such as "A poll takes up to 6 choices." and turn Send off, as Find a date does with "up to 5"? It needs the words.
- **A wishlist link you just added can be folded away:** adding the eleventh folds the list to nine links and Add, and a link added while it is folded only moves the count (C4; the close's review). Open the list when a link is added, or keep it?
- **Seven spots on the narrowest phone** (320 points wide): the row scales down so each is about 39 points across, under the 44 the app keeps for a tap. Let the row wrap or scroll there, or leave it?
- **What counts as one emoji** (the close's access audit): for a Rounds+ group the server also takes several emoji joined by the invisible joiner, an emoji with a skin tone it doesn't take, © and ™, and a pair of letters that is no flag. Tighten the rule in a later migration, on the server and the phone together, or leave it?
- **The spec's `wishlist_items` row** still says up to 10 links (`docs/spec/v1-feature-spec.md`). Change it to "10, or 30 with Rounds+"?
- **A real Android phone** for Google's emoji picker is still owed before 2.0 ships (Caleb, Dec 27: "An emulator now, a real phone later"): phone step 3.

From Menus piece 1 (each is in `docs/sprints/menus-1.md` and its part notes):

- **The defaults A1 to A10, B1 to B7 and C1 to C4** wait on Caleb. The ones a person sees: words wrap where the board ends them in "…" (A3); the pay letter is drawn as on the pay links screen and grows with the text (B1); Make it a round's people icon has no box (B2); the date tile on Which event? keeps its room above and below (B3); the Every row's plus button sits a little further in than the board draws it (C2); the tick keeps its room on every Repeats box (C3); New event's icon stays centred beside a wrapped title (C4). Keep them?
- **Make it a round's one choice is heard as "not selected"** by a screen reader, as it was before (B5), though it is a single action. Drop the "selected" from it?
- **Tiles that aren't menus kept their look,** as the plan's "Not yet" says, and a few sit close to one: the split-between pills on Add expense, the chip-in's share tiles and the Who hasn't tiles. Leave them, or draw them in the new look too?
- **The pay letter tile is drawn in three places** (ways to pay, the pay links sheet, the pay links card on Settle up and Your profile), the third still a fixed square. Make it one shared tile?
- **`PayWayTiles` and `AutoNudgesTile` draw rows now** and keep "tile" in their names. Rename them (`/change-name`), or leave them?

From Photos piece 1 (each is in `docs/sprints/photos-1.md` and its part notes):

- **Staging setup before the phone steps** (`docs/sprints/photos-1-phone-steps.md`, "Before you start"): the test switch on, so `set_test_plus` gives a group Rounds+ without buying, and the Vault secrets for pushes, so a removed photo's files are deleted there.
- **The defaults A1 to A15, B1 to B21, C1 to C21, D1 to D13, E1 to E10, J1 to J8 and the close's Z1 to Z4** wait on Caleb. The ones a person sees: guests outside the group and one-offs get no photos (A1); a blocked person's photos are hidden from whoever blocked them (A2); at most 20 uploading per person per event and 300 starts an hour (A5); newest first by when it was added (A13); a reported photo is hidden from its reporter only (A14); the rings fill in steps (B1); with Rounds+ every event has Photos, a date poll too, and a cancelled one only while it has photos (B2); a friend's photo that arrives while you are scrolled down waits until you are back at the top (B8); the heading folds on Details too (B9); the shared buttons instead of the boards' pills (B14, E5); "Saved" lasts while the photo is open and a later visit can save a second copy (C3); no working state on Save, Share, Remove or Report (C4); someone who left reads "Someone" (C8); a second row of photos in the album from 30 (D1); year pills only from two years (D3); the Crew card only once the album has a photo, and no card or row for a group that never had Rounds+ (D5, D6); the end date gets its year once it isn't this year (E4); both padlocks at 18 (E6); a waiting photo is made smaller ahead of its turn, about 10 MB held for twenty (J5). Keep them?
- **An upload is lost when the app is closed** before it lands, and has to be picked again (Part A). Keep, or have the queue remember across a restart?
- **A failed upload says so only on the Photos page.** Once nothing is still uploading the switch's ring goes, so someone on Details or anywhere else in the app isn't told (the close's review; Builds 3 says uploads "say so if one fails"). Add a mark on the switch or a toast, which needs a board, or leave it?
- **The app differs from its boards** in six small ways the Join left for the phone (`photos-1-join.md`, "Where the app differs from its boards"): the upload ring also shows on the Photos page, the toasts carry the shared check where the board draws a picture, the viewer's sheets carry the shared close button, and the goldens use three sample pictures. Change the app, or redraw the boards?
- **Who can take a photo down** (the close's access audit): the group's owner can't remove a photo on an event that isn't for them, since they can't see it; and someone who leaves the group can no longer remove the photos they added, which stay (Decided 5). Let the owner remove any, and let a leaver take theirs down?
- **A reported photo** is hidden from its reporter by the app and the album's read, not by the access rule itself, as a reported message is. Tighten it in a later migration, or leave it?
- **The store listing and the privacy answers** (`docs/app-store/`, Play's data safety) don't yet say the app stores the group's photos and adds photos to the phone's library, never reading it. For `release-2-0`.
- **No photo off a phone has been measured.** Part A's 0.5 MB is from sample pictures; phone step 4.6 reads real ones.
- **The Album card on Crew** is a candidate stop at the next tour pick (`docs/tour-pick.md`); all nine places are taken.

From 1.6.0's release prep (`docs/releases/v1.6.0.md`):

- **The What's new cards** changed from the approved boards' four: birthdays took card 4, drawn from `V2BdayHome`, and Nudge moved to Also new. The tour isn't on the cards, only in the store's What's new. Keep them?

From Chat piece 7 (each is in `docs/sprints/chat-7.md` and its part notes):

- **The defaults A1 to A6 and B1 to B4** wait on Caleb. The ones a person sees: with no connection, a saved chat that has cards shows 300 ms later (A4); a card that comes in under a message in view, while you read further up, pushes down what is under it (A6); Nudge on a cost you paid, opened from the chat, still leaves for the Money tab (B4). Keep them?
- **A bring list item far down the list** scrolls into view while the page is still sliding in, two movements at once (found on the simulator, Dec 22). Open the list already at the item?
- **A headcount's row carries its event's id** to every group member (the close's access audit; from Chat piece 2). Someone outside the event's circle, reading the server directly, could learn that an event was made from it, never its name, day or people; the app shows them nothing. Hide the id in a later migration, or leave it?

From Birthday piece 3 (each is in `docs/sprints/bday-3.md` and its part notes):

- **The defaults A1 to A10, B1 to B13 and C1 to C5** wait on Caleb. The ones a person sees: a chip-in can be started in the 7 days after too (A2); a leaver keeps their share, counted and named (A5); a deleted organiser takes the chip-in and everyone's shares (A6); the seeded organiser is Sam with new pay links, which also show on Money (A8); Start a chip-in is a full screen, not a sheet (B1); "Add your pay links" opens Edit profile (B3); the Venmo note is "Gift chip-in" (B4); the organiser's pencil, and Cancel only until a friend has paid (B7); Done and Undo after Mark as paid, "Change your part" once in (B8, B9); the chip-in mark wins over an earlier claim, which comes back if the chip-in goes (C1); the link match also ignores case and `http://` (C2). Keep them?
- **An organiser who leaves the group** can't change or cancel their chip-in any more, and nobody else can (the access audit's note); friends can still chip in, and it shows their name and pay links. Fine, or let any friend cancel one whose organiser has left?
- **The plan's Gift chip-in row** shows the new total at once when you come back from the chip-in; only the chip-in screen grows its bar. Grow the row's bar too?

From Birthday piece 2 (each is in `docs/sprints/bday-2.md` and its part notes):

- **The defaults A1 to A11, B1 to B8 and the close's C1** wait on Caleb. The ones a person sees: a wish's name is optional, and a nameless one shows its site (A1); friends can claim in the 7 days after the birthday too (A3); a friend who leaves the group loses their claims there, quietly (A4); a tap on your own wish opens "Change this link", which no board draws (B1); no mint fill on a claimed wish, as the board draws (B2); "You're getting this" and Undo go on two lines when they don't fit (B3); the plan row counts your own claim as taken (B7). The close took the golden-failure images two joins had committed out of git and ignores `**/failures/` (C1). Keep them?
- **Undo sits a few points right of "You're getting this"** when the two wrap (simulator, Dec 18). Its word is centred in a 44-point tap box (`friend/wish_tile_end.dart`). Left-align it in the box, keeping the tap area?
- **Removing your own link** is at once, with no confirm and no Undo, and takes any claims on it with it, telling nobody (Builds 8). Add an Undo toast, or keep it?
- **Home's heads-up line says "chip in on a gift":** settled by `bday-3` merging into `dev` (PR 130, Dec 18), so the line is true for 1.6.0.

From Birthday piece 1 (each is in `docs/sprints/bday-1.md` and its part notes):

- **The defaults G1 to G9, A1 to A14, B1 to B9, C1 to C10, D1 to D12, E1 to E10, J1 and J2** wait on Caleb. The ones a person sees: the Birthdays switch is the birthday person's own, and off it stops friends' pushes and the crew chat line but not the plan or the card (A2); the heads-up only for a plan that opened on time, to friends in the group then (A3); friends see notes from people they blocked (A4); "in 2 weeks" from 7 days out (B2); at most 5 faces on the last call card and 4 on your own Home card, where the boards draw 5 (B4, E4); a greyed "✓ Signed" after signing until you leave (C1); "Your note went out with the card." once sent, and no reminder line from the day before (C4, C5); the envelope's coral letter seal, not the group's photo (D1); Say thanks only on a card from today (D4); only the first seven notes land one by one (D8); no envelope on a plain tab switch (E1); Birthday cards rows in plum, mint, sunny, coral (E5); the crew chat line is the board's sunny pill and counts as new for everyone (E7); your own "Your birthday · today" leaves Coming up while your card shows (J1). G1: the canvas was copied at its live version `1797482077-6c8d`, not the plan's; say if anything but notes moved on it. Keep them?
- **`NoBirthdayRepository`** (`lib/features/birthday/no_birthday_repository.dart`), the stand-in from before the server was wired, is used by nothing in `lib/`, only by its own check in `birthday_seams_test.dart`. Remove both through `/prune`?
- **Lock-screen push boards** (`V2BdayPush`, `V2BdayPushMore`) keep their mocks because a test can't draw the lock screen. `docs/board-shots.md` covers them only as "the phone's own screens". Name push boards there, so later pieces don't argue it again?

From Sprint 18 (each is in `docs/sprints/sprint-18.md` and its part notes):

- **Staging setup before the phone steps** (`docs/sprints/sprint-18-phone-steps.md`, "Before you start"): the site's hostnames on the Turnstile widget (its site key is in `web/js/config.js` since Dec 18); `TURNSTILE_SECRET_KEY`, `RESEND_API_KEY` and `WEB_BASE` (with the `dev` preview's address) on staging's functions; Pages' Root directory and `dev` previews; `WEB_BASE` in `.env.android.json`. The functions themselves are already deployed on staging by the merges.
- **The defaults A1, A3 to A10, B1 to B13, C1 to C5, C7, D1 to D5, D7, D8 and the close's Z1** wait on Caleb. The ones a person sees: the sign-in step on the website has no board (B3); "Hosted by" hides once the name is known (B5); Remove event says what guests see (B7); no sample invite link on the home page (B8); "Keep this for the app" sits in the answered card with quiet buttons (C1) and its words (C2); the claim also runs at each signed-in launch (D1); someone with no group lands inside the first one-off that came over (D3); "Answered an invite on the web?" between Your groups and Settings, for everyone (D4); Send a new code with no wait (D5). Keep them?
- **Sign in with Apple on the website:** set up its Services ID now (steps in `docs/sprints/sprint-18-part-b.md`), or leave email only until v2?
- **Your profile for a web-made account** asks for the name again, though the website already has it. Fill it in (one more read before the step)?

From Tour piece 1 (each is in `docs/sprints/tour-1.md` and its part notes):

- **The defaults G1 to G7, A1 to A6, B1 to B7, C1 to C5, D1 to D8, E1 to E6 and the close's** wait on Caleb. The ones a person sees: the Reply stop rings the first plan on Home still waiting on you, Up next included (D1, the one change from the plan); the after-setup wait is counted, since PR 122 a fixed 1.5 s after Home shows, over "You're in" (A1, Caleb's pick); a sheet opened before then puts the offer off to the next plain open (A2); Settings closes to its own tab's root before the tour (A3); the tip sits 18 points from every spot, 4 lower than the board at the group selector (B3); stops are announced rather than focused (B4); Not now spans the window's width (C5); a tab stop's spot hugs the tab's icon and label plus `space-3` each side (the close). Keep them?
- **PR 118's web answers toast and the offer.** Both are in `dev` since Dec 18. A slow claim that lands within seconds of a first group's setup can put its toast up just as the offer rises, under the blur like "You're in" since PR 122. Waiting for toasts would undo that pick. Hold the claim's toast until Home has told the after-Home gate, or accept the rare overlap?
- **Largest text on a small phone.** The Crew tab's Owner chip overflows by 22 points when a friend owns the group (from before the tour), and the crew chat card is taller than the room under the Crew title, so stop 7's ring can't be whole there. The tab bar's labels at that size shrink and read close together under the tip. Fix the chip in a small `fix/` branch, and leave the rest?

From What's new piece 1 (each is in `docs/sprints/whats-new-1.md` and its part notes):

- **The defaults G1 to G7, A2 to A6, B2 to B12, C1 to C7 and D1 to D5** wait on Caleb. The ones a person sees: the 1.6 words tuned to `dev` (C1: Plans' line says the crew chat makes events and date polls; Nudge's where line "Your event, Waiting on"); one-off plans as the first Also new line and "Tap a reply…" dropped (C2); leaving Home before the deck (a push's page, another tab) waits for the next plain open (A3); on the smallest phone at the largest text the heading, window and button scroll together, which no board draws (B3); a one-card release reads "What's new" with no count (B6). Keep them?
- **The "Design:" commit for the cold start.** Motion 46 (`design/motion/MotionWhatsNew.dc.html`, the canvas board), its row in `design/INDEX.md` and the Window README's "It rises…" rule still draw a beat and a rise at a cold start; since Dec 16 the deck is in place under the launch. Redraw Motion 46's launch half and copy it in, or leave it until 1.6.0 ships and the boards become the app's screenshots?
- **The picture's "Not now"** is a pill with words, as the What's new board draws it; the chat itself shows a small ×. Match the chat?

From Notifications piece 1 (each is in `docs/sprints/notify-1.md` and its part note):

- **Settings' Chat messages line** still reads "New messages in an event’s chat." With it off, a mention now still comes. It waits for `notify-2`, which rewords Settings, unless Caleb wants it sooner.

From Chat pieces 4, 5 and 6 (each is in `docs/sprints/chat-4.md`, `chat-5.md`, `chat-6.md` and their part notes):

- **The defaults** G1 to G9, A1 to A5, B and C1 to C7 (piece 4), 5A1 to 5A7 and 5B1 to 5B9 (piece 5), A1 to A9 and B1 to B11 (piece 6), and PR 107's and PR 106's, wait on Caleb. The ones a person sees: Split it's people are the group's members Going (C1); a message with several days makes an event on the earliest (C2); the "From your message" banner moves a form's fields down 4 points (C5); faces stop at 4 on a card (5B1); a poll that became an event keeps "started a date poll" (5B5); chips only for a message sent from this phone while the chat is open (A1); a Nudge that comes back later today names the time (B4); the crew chat's + lands its card with no glow. Keep them?
- **A cancel isn't live on a card outside the event's own chat.** Since Caleb's Dec 15 call every card is in the crew chat, where a cancelled event's card dims only the next time it's read, and the `V2ChatCardGone` board draws a "Sam cancelled Leftovers lunch" line in the crew chat that the app doesn't post. Have the server post that line in the crew chat (it would dim the card live, and needs a small migration), or leave it?
- **A message can make more than one thing** (found on the simulator, Dec 15; the review agrees). The server guards one line per thing made, not per message, so holding the same message again makes a second event or poll with its own line. Hide an action once its message has made one, or keep it?
- **The "Design:" commit.** `V2ChatHoldPlan`, `V2ChatSuggest`, `V2ChatCardGone`, `V2ChatMadeLines` and `V2ChatAddMenu` (and their dark twins) were redrawn on the Chat canvas on Dec 16 after Caleb's calls, but `design/` still has the old ones. Copy them in now? With it, `V2ChatMadeLines`' golden is remade with no event or poll line in an event's chat (today it still draws both).
- **Two icons drawn twice:** `plan_event` / `calendar_add` and `plan_poll` / `calendar_days` are the same calendars at stroke 2 (hold menu, chips) and 2.2 (card tiles), as their boards draw them. Fold each pair into one through `/prune`, or keep both?
- **From the access audit, neither new in kind:** Realtime sends a deleted `date_poll_votes` row to any listener as its two ids (no answer), as `rsvps` and reactions already do; and a direct read of `date_poll_votes` or `rsvps` still shows a blocked person's answer, where the cards hide it. Fix both tables' way together in a later piece, or leave them?
- **Sending on the simulator** once went out with half a message and sometimes needed two taps. These pieces didn't change sending; phone step 10.6 checks it on a real keyboard.

From Nudges piece 1 (each is in `docs/sprints/nudges-1.md` and its part notes):

- **The defaults A1 to A16, B1 to B7 and C1 to C9** wait on Caleb. The ones a person sees: after a nudge, No answer yet reads "Asked today" (B2); the pay push names the cost as typed, "about Groceries" (A8); Waiting on shows on past events too (B4); the going counts move under the faces (B5); the automatic nudges sheet saves as you go, with no Done (C4); the Nudges switch sits in Group settings under Mute, not the retired Settings tab the board draws (C1). Keep them?
- **The Nudges switch quiets every nudge kind from the group,** Secret Santa and date poll nudges included (A5), while its line says "Asks to answer, pay or bring something". Keep it broad, or narrow it to the event nudges?
- **Members can read an event's automatic-nudge choices** (A4, the access audit's note): the four `events.auto_nudge_*` columns come with the event row. They say only how often the host asks. Fine, or hide them from everyone but the host?
- **A balance nudge to someone with nudges off** still writes their bell row; only its push is held back (A5). Hold the row back too?

From Money piece 1 (each is in `docs/sprints/money-1.md` and its part notes):

- **The defaults A1 to A7, B1 to B11 and C1 to C10** wait on Caleb. The ones a person sees: an edit from a phone on 1.5 keeps an estimate set on a newer phone (A1); who came is who is Going when the host opens the offer (A4); a repeat's next event and an event made from a headcount start with no estimate (A5, A6); a one-off's offer shows on every group's Home (C2); the split's card folds away without the mint an approved request turns (C10). Keep them?
- **One amount field or two** (B10): the cost per person sheet has its own copy of the cost form's amount field, since the plan kept `lib/features/expense_form/` out of Part B. Make it one field with an optional heading?
- **Found on the simulator, Dec 14:** pull to refresh on Home doesn't read the split offers again; a cost split $15.01 and $15.00 reads "$15 each" on its line; Home's Up next card doesn't show the estimate. Change any of them?
- **`split_offer_closed_at` is readable with the event** (A3, the access audit's low): a member can tell the host split or said Not this time, and when, but not who or how much. Fine, or move it to a host-only table in a later piece?

From Chat piece 2 (each is in `docs/sprints/chat-2.md` and its part notes):

- **The defaults A1 to E15:** each part note lists its decisions as defaults waiting on Caleb. The ones that change what a person sees: Make it an event shows under every open card, dimmed until someone is In (D1); the headcount folds away once it's an event, as the motion board has it, where `V2HeadcountDone` keeps it Closed (D2); the event's card is the Events tab's, without the board's faces row (D3); the Ask and New poll sheets close with an X, not Cancel (D10, E5); a choice shows four faces at most (E14). Keep them?
- **Spec rows** (A3): `group_message_reactions`, `headcount_answers` and `chat_poll_votes` have their own `id`, and copies of their chat's id for Realtime. The repo's spec has them; copy them to the claude.ai spec.
- **A golden per board state** (E11): the event chat's `V2ChatAddMenu` state has none, because the check names one golden per board. Teach the check about states, or leave it to widget tests?
- **The circle tile's faces** (Caleb, Dec 14): the faces left the Crew tab's circle tiles so they match New circle's height. If they should come back, the one-line form puts them right of the name.

From Chat piece 1 (each is in `docs/sprints/chat-1.md` and its part notes):

- **The old menu boards:** `MvpChatMenu`, `MvpChatMenuOwn` and their dark twins shipped in 1.5.0 and now draw the hold menu in their goldens. Keep their rows in `docs/built-boards.json`, or retire them now that `V2ChatHold` and `V2ChatHoldOwn` show the same screen?
- **Where the build differs from a board** (Parts D and E): "9+" past 9, Who reacted as the app's shared sheet with "Like" and "Love", the hold lifting in place, no "No one by that name" state for @. Fine as built, or redraw the boards?
- **Reaction deletes heard live** (`/rls-audit`): Realtime sends a deleted `message_reactions` row to anyone listening, without the read policy, as two ids. Nothing readable leaks. Fix in `chat-2` by hearing deletes as "read again" on a per-chat channel, or leave it?
- **Should-fix from the review:** the reaction art's stroke and bar widths (`chat_reaction_art.dart`) are numbers in the painter rather than in `chat_reaction_amounts.dart`. Move them with the next chat piece?

From Sprint 17.6 (each is in `docs/sprints/sprint-17.6.md`):

- **The store badge files:** the cloud containers can't download Apple's or Google's badges. Add each from the Mac when its link goes public, or allow those two hosts in the cloud environment's network settings so a thread can?
- **Part B's defaults B1 to B4** (the hero's button with no store link, the header's nav, where the demos live, the closing wordmark at large text): keep?

From Sprint 17 (each is in `docs/sprints/sprint-17.md`):

- **The More button on a one-off's Event tab** (decision 14): `V2OneOffInside` shows only the bell, but without More the host can't edit, cancel or add a cost. Keep it?
- **A link with no token opens the event in the app only for its host** (decision 13). A member who taps it gets the web page in the in-app browser. Worth a server function so members land on the event?
- **The Turnstile site key and secret** for the guest page and the `guest` function, before v2 ships.
- **Rough edges:** a one-off can't start as a date poll (`create_poll` is group-only), and the bell's money rows stay group-scoped. Which sprint?

From Sprint 16.7 (each is in `docs/sprints/sprint-16.7.md`):

- **`NSContactsUsageDescription` stays** (decision 1): iPhone's add-to-calendar screen may reach Contacts for places, and iOS closes an app that does so without the line. Fine?
- **The Sprint Plan on claude.ai** needs the 16.7 entry, from `docs/sprints/sprint-16.7-entry-draft.md`.

From Sprint 16.6 (each is in `docs/sprints/sprint-16.6.md`):

Caleb took the defaults on decisions 1 to 7 (Dec 8). Still open:

- **`AppChip` overflows by about 3 pt** at the largest text on the smallest phone. It shows on the Secret Santa card's "Not this year" chip, which only a host who said Not this year now sees. Fix the shared chip, which touches every chip, in a later sprint?
- **The push icon:** is there a second "Rounds" app with Flutter's logo on your iPhone? Phone step 5 deletes it. Every icon in the repo and in the built app is the Rounds mark (checked again Dec 8), so the cause is on the phone.
- **What's new in the 1.5.0 release notes** (on `sprint-16.6/release-1.5.0`): your words before it goes into App Store Connect?
- **The open poll "Cabin weekend"** shows under This week on Events, with no day ("JAN ?"), as Sprint 7 built it. Worth changing later?

From Sprint 16.5 (each is in `docs/sprints/sprint-16.5.md`):

- **The rough edges** wait, Caleb said on Dec 8. They are:
  - a new migration to clear the 4 lint warnings;
  - the 40-character cap on the circle name field;
  - "Do it again" keeping the circle.

  Which sprint?
- **The Sprint Plan on claude.ai** needs the 16.5 and 16.6 entries. Until then, both are built from the draft.

From Sprint 16 (each is in `docs/sprints/sprint-16.md`):

- **Two people sharing an avatar colour** within a group is possible with fifteen colours picked from the account id. Is that fine, or should a group nudge clashes apart?
- **The selected group's profile row and Your groups** share the crew icon. Keep, or give Your groups its own?
- **`cases_test.sql` in CI:** add a step that resets, loads the cases and runs it?
- **`/prune`:** the RD003 paths, `CrewRepository.myGroupId`, and the v1 money and poll functions once only v2 calls them.
- **The phone steps say "local stack only".** Staging now has the migrations but not the cases. Seed the cases on staging too?

From Sprint 15 (each is in `docs/sprints/sprint-15.md`):

- **Decisions 4 to 16** were made while building, each to keep or change. The ones most worth a look:
  - 11: no 2-second wait before the offline banner, matching every other screen, where the README asks for one;
  - 13: the banner's saved time drops under "You're offline" when the two don't fit, a change to the shared banner;
  - 5: a store page that won't open shows a toast with Retry;
  - 8: the banner shows over live plans too while offline.
- **Reports:** who reads them and how fast (`docs/app-store/reports.md` proposes Caleb, within 24 hours, with a daily look). Build an email nudge for a new report in a later sprint?
- **`NSContactsUsageDescription`** is still in `Info.plist` with no feature behind it (Sprint 5's question). Remove it before review?
- **`ITSAppUsesNonExemptEncryption` = `NO`** in `Info.plist`, so App Store Connect stops asking on every upload. Add it?
- **The board and the OfflineBanner README disagree** on the banner's padding (`space-2` against `space-3`, decision 12). Which wins?
- **Secret Santa from year to year** (asked Dec 6): pairs belong to one event and last year's match isn't remembered. Add pairs that copy over from last year, or a one-way "not the same as last year" rule, in a later sprint?

From Sprint 14.5 (each is in `docs/sprints/sprint-14.5.md`):

- **Decisions 5 to 21** were made while building, each to keep or change. Caleb said yes to 22, the feed redirect, on Dec 6. The ones most worth a look:
  - 5: one open report covers reports of a person only, not of messages;
  - 6 and 7: what isn't counted (a device re-registering, polls, the repeats job, retries);
  - 8: `join_group` with no address header skips the count per address;
  - 12: the Turnstile page at `WEB_BASE`, so the widget lists `roundsapp.net` and not `localhost`;
  - 15: with more than 100 unread, the New line sits at the top of the first page;
  - 19: Android's `allowBackup` is off, which also stops backing up the theme choice;
  - 21: the plan test now checks that an index is used, not which one.
- **The access audit's two nits:** revoke `service_role`'s rights on `rate_counts`, and its execute on `check_rate_on_insert` and `photo_folder_has_room`, in a later migration, or leave them?
- **A delete inside an older chat page** already loaded shows only after the chat is reopened. Fine for now?
- **The longer invite code.** The review asked for 8 characters instead of 6. It waits for the Join board to be redrawn with 8 boxes; Invite to group and the invite page show the code too. Since this sprint, wrong codes are limited per address as well as per account (10 an hour each), so it's less urgent. Redraw the boards, then build it in Sprint 15 or later?
- **Passwords:** on live only Apple's reviewer account has one; the test people have one on the local stack only. Friends use the email link or code, or Apple. The Auth settings (minimum length 8, leaked-password protection) guard only those accounts. Live has no test people (checked Dec 9).

From Sprint 14 (each is in `docs/sprints/sprint-14.md`):

- **The launch's decisions 17 to 21:** one circle opening for both motions; Home's cascade keeping Motion 23's order (the board's tab bar comes two staggers earlier); the steady spin with no curve token; `easeSettle` for the boards' ease-out; the minute on the app clock.
- **Motion 2's board is retired** (Caleb, Dec 6): it is off the canvas, and its file and its rows in `design/INDEX.md` are gone.

- **Decisions 1 to 8** were made while building, each to keep or change. The ones most worth a look:
  - 2: the switch shows at once, with no cross-fade;
  - 3: the Android navigation bar see-through, its buttons following the theme;
  - 7: `SystemBars.onBg` replaced by `onLight` and `onDark` without asking first.
- **Your profile's Settings row** still says "Notifications, calendar feed, account". Add "appearance"?
- **The text field's cursor and focus ring** are `plum`, as the board draws them. In dark that is about 3.1 to 1 on `surface`, the faintest edge in the app. Keep it, or ask for a brighter ring in dark?
- **`web/terms/` and `web/delete-account/`** have no dark styles. The plan names only the invite page. Add them?
- **"Make a new link" is underlined** where `MvpCrewInvite` draws no underline (from Sprint 13). Keep it?
- **Home's half of Motion 2 and Welcome's buttons rising one by one** stayed out, since Sprint 14 adds no motions. Put them in Sprint 15, or leave them?

From Sprint 13 (each is in `docs/sprints/sprint-13.md`):

- **Decisions 7 to 10 and 17 to 22** were made while building, each to keep or change. The ones most worth a look:
  - 7: Copy invite link in an event menu copies the group's link;
  - 9: the overall cap of 200 wrong lookups an hour can close every preview;
  - 18: Enter a code hidden for someone already in a group;
  - 21: Motion 1 at about 2.9 s against the board's 3.3 s.
- **`invite_preview`'s unused photo paths:** drop them? That means changing the committed migration before it goes to live, or adding a second one.
- **Renames for `/change-name`:** the "new code" names behind Make a new link, `signInSendCode` holding "Send link", and `PendingInviteStore` serving the seen invite too.
- **Two older local-stack failures** (`cold_start` since Sprint 6, `live_answers`), and local-stack files breaking each other when run together. Fix in the next sprint?
- **Home's half of Motion 2 and Welcome's buttons rising one by one:** moved to Sprint 14's questions.

From Sprint 12 (each is in `docs/sprints/sprint-12.md`):

- **Decisions 9 to 33** were made while building, each to keep or change. The ones most worth a look: 28 (your face opens in as a circle, not the board's scale, so the initial never changes size), 21 and 22 (the label as typed in "You're bringing …", and the foot saying "something else" instead of naming an open thing), 17 (the card's bottom padding `space4`, the board's `space3`), 12 (claims freed when someone leaves, the things they added kept) and 15 (the push and bell words, no board).
- **The host board's order** (claimed first, `MvpBringHost` and `MvpEvent`) is treated as a drawing slip (decisions 1 and 16). The boards could be redrawn to match.
- **`/prune` candidate from Sprint 12:** the ×, a copy of `AppLinkTile`'s private badge (decision 19). Make one shared badge?
- **Deno in CI:** `send-push` gained `slot_removed`, and its tests still never run.

From Sprint 11 (each is in `docs/sprints/sprint-11.md`):

- **A group's only member can't delete their account.** `delete_account` refuses any owner, an owner can't leave, and there's nobody to transfer to. Apple wants deletion possible from inside the app. One way: when the owner is the group's only member, deleting the account deletes the group too. Which?
- **Decisions 10 to 37** were made while building, each to keep or change. The ones most worth a look: 25 (Delete account stops before anything is removed if the photo can't be deleted), 33 ("Make a new link" inline, its tap area the words alone), 24 (the owner's sheet words, no board), 11 (what the feed holds: no open polls, the last 90 days, a timed event two hours long).
- **The `web/` drafts** need Caleb's read, the help address and a date before they're hosted.
- **The other ask-first sheets** (member, manage, chat, cancel) could move onto `showAppConfirmSheet` (decision 29), which settles Sprint 9's "one shared ask-first sheet?" for the new ones only.
- **`/prune` candidates from Sprint 11:** removed in Sprint 14.
- **Deno in CI:** `ics` adds 34 tests that never run here or in CI.

Settled by Sprint 11: Sprint 10's "no way to add pay links after Not now" (Edit profile has them), Sprint 6's "Not now is final until Settings" (Turn on asks the phone if it was never asked, decision 9), and Sprint 4's "real accounts can't sign out" (Settings has Sign out).

From Sprint 10 (each is in `docs/sprints/sprint-10.md`):

- **Decisions 11 to 53** were made while building, each to keep or change.
- **The push words** (decision 16) were written by the build: "Jordan paid you back", "You owe Jordan $18. Pay them back when you can." and the new-cost line.
- **The bell's nudge row** drops `MvpInbox`'s "for Cabin weekend": a nudge covers every event between two people. Keep it short, or name the events?
- **Cost and pay-link rows wrap** on Settle up and the pay links card, against the ListRow README's one line and "…" (decision 39). Fine, or cap the note and event line?
- **Home's Balances shows at most three rows** (decision 41). The boards draw two.
- **The pay links sheet asks once per person per phone** (decision 27). Since Sprint 11, Edit profile adds links any time.
- **The Events tab's Past list money line** (`MvpEventsPast`: "You owe $18", "all settled") isn't in the entry, so it isn't built. Add it?
- **The host's More menu scrolls** at the largest text on the smallest phone, with four tiles. Fine?
- **Shared names:** the offline banner's cap reuses `chatNoticesMaxShare`, and someone who left reads `santaSomeoneWhoLeft`. Rename them to general names (`/change-name`)?
- **`/prune` candidates from Sprint 10:** removed in Sprint 14.
- **Deno in CI** matters more again: `send-push` changed twice this sprint and has never run.

From Sprint 9 (each is in `docs/sprints/sprint-9.md`):

- **Motion 9's rising rows on a tab switch:** no tab switch has them, because the TabBar README says "Nothing slides". Which wins?
- **Keeping chats on the phone** (the offline fix): fine as built, with the last 200 messages per chat?
- **Decisions 6 to 28** were made while building, each to keep or change.
- **A muted chat still gets its bell row** (decision 8). Should mute also leave the bell alone?
- **The grey lines' words** (decision 12). Only "moved the time" has a board. The build adds the day ("Sat, Nov 28 at 5 PM") and words the other changes itself.
- **A cancelled event's chat** has no message box and no notice (decision 15). Does it need a board?
- **The push is cut to 200 characters** (decision 7). Is that the right length?
- **Reports have no "remove message" action** in the app (decision 10 and the note's "left out"). Is the dashboard enough?
- **One shared ask-first sheet?** The chat's sheet is the third copy of the shape, after cancel and the member sheets (decision 28).
- **Deno in CI** (Sprint 6's question) is more pressing now: Sprint 9's `send-push` changes have never run.

From Sprint 8 (each is in `docs/sprints/sprint-8.md`):

- **Decisions 6 to 13, 15 to 17 and 20 to 26** were made while building, each to keep or change. Caleb answered 5, 14, 18 and 19 on Dec 1 (the note's "Answered by Caleb").

From Sprint 7 (each is in `docs/sprints/sprint-7.md`):

- **Decisions 6 to 29** were made while building, each to keep or change.
- **The cancel sheet on a poll** says "Everyone who was invited will be told", but only those who voted are told (decision 9). It joins Sprint 6's question on the same sheet, below.
- **`refuse_answer_after_cancel`** now also refuses an answer to a poll. Rename it (`/change-name`)?
- **The bell's coral button** goes to the first waiting row, whatever its kind; `MvpInbox` draws Vote as fill under a coral Reply. Keep "one coral per screen", or Reply coral and Vote always fill?
- **A cancelled poll is in no list** (decision 11): it has no day, so it is neither upcoming nor past, and opens only from the bell. Fine?
- **Votes aren't live** (decision 12). Add `date_poll_votes` to Realtime, as `rsvps` is?

From Sprint 6 (each is in `docs/sprints/sprint-6.md`):

- **Who a cancel tells.** The cancel sheet says "Everyone who was invited will be told" (`MvpEditCancel`), but the server tells only those who replied, as the spec and `MvpEventCancelled` have it (decision 8). Change the sheet's words, or tell everyone?
- **The next event of a repeat** pushes "invited you" every time it is made (decision 7). Too many for a weekly event?
- **Push times are always 12-hour** (decision 12). Should `device_tokens` also record the phone's 24-hour setting?
- **Not now is final** until Settings' banner in Sprint 11 (decision 14). Is that the "ask again later" the build notes mean?
- **The in-app banner's corner** is `radius-md` (the token's "banners") where Motion 9 draws 22, nearer `radius-lg` (decision 18).
- **Deno in CI:** the 59 `send-push` tests never run under Deno. Add a `setup-deno` step to CI?

From Sprint 5 (each is in `docs/sprints/sprint-5.md`):

- **Decisions 12 to 31** were made while building, each to keep or change.
- **The tappable answer chip** against the Chip README (decision 25).
- **`NSContactsUsageDescription`**, which the calendar plugin never uses (decision 30).
- **A cancelled event can't be edited,** so its series can't be ended from it. Is that fine?
- **"I'm in" and wish lists still work on a cancelled event's Secret Santa.** Should they be refused too?

From Sprint 4 (each is in `docs/sprints/sprint-4.md`):

- **The new words** have no board, since the screens and the email say "code" until Sprint 13's link. Are they fine as written? The note's "Waiting on Caleb" lists them.
- **Sign in again** on "You've been signed out" goes to Welcome, but the board links Log in. Which one? (decision 23)
- **A wrong code in the resend minute** shows a disabled "Try again in 0:24" where `MvpCodeWrong` draws a live "Send a new code". Is that right? (decision 20)
- **The guess limit is per account,** and making accounts takes only an email. Is that enough with Supabase's own rate limits? (decision 16)
- **Real accounts can't sign out** in the friends' build until Sprint 11 (decision 18). Is that fine for December?

From Sprint 3 (each is in `docs/sprints/sprint-3.md`):

- **Motion 24's ring** pulses in half-turn beats (`easeGlide`) where the board turns steadily on a linear curve, which has no token. Add a linear token, or keep the beats? (decision 21)
- **The RSVP's tick:** `MvpSantaEvent` draws the event page's RSVP with a tick on the picked answer; `MvpEvent` and `MvpEventMenu` don't. The build follows the two without (decision 24).
- **A friend who leaves after the draw** can no longer read whom they buy for (decision 13). Should they?
- **The draw isn't uniform:** every allowed match comes up, not each equally often. Does that matter?
- **Copy with no board** (decision 27): the errors, "None", "Nobody's in yet", "Someone who left" and the rest. Fine as written?

From Sprint 2 (each is in `docs/sprints/sprint-2.md`):

- **A lapsed session:** settled in Sprint 4. The router shows "You've been signed out" (decisions 6 and 17 there).
- **A problem toast always has Retry.** Edit's "Only the person who made this event can edit it." has one that just reloads. A toast without Retry needs the Toast component and its README to change: worth it?
- **Sprint 1's `.maybeSingle()` reads:** fixed in Sprint 4 (decision 12).

Sprint 1's "Waiting on Caleb" list was settled as decisions 19 to 30 in `docs/sprints/sprint-1.md`. Decisions 28 to 30 also settle three of Sprint 0's questions: the 3.1x size tests, the pinned large titles on Events and Crew, and the waits named in `timing.dart`.

From Sprint 1:

- **The EmptyState README and `MvpCrewSolo` disagree** on the just-you empty state's spacing: `space-8` above and below, against no space above and `space-6` below. The build follows the board. Should the README win?
- **Crew's small Invite draws a 16 pt plus on the boards;** the app uses `icon-sm` (18), so it is 2 pt wider. Should the small button's icon be `icon-sm`, or does it need a token of its own?
- **Six Sprint 1 files were folded into shared components** without asking first (none was ever on `main`). The sprint note lists each one and where its job went. Caleb: fine as is?

Carried from Sprint 0:

- **Picture-size tokens** for the empty-state picture (96) and the error picture (120×80). Until they reach `tokens.json`, both use `avatarLg` (64).
- **The sheet's grabber is 36×4** (the boards draw 36×5, which isn't a token), and its 44 pt close button makes the header 44 tall where the boards draw 36.
- **`/prune` candidates:** settled in Sprint 14. The `.gitkeep` files and the placeholder lines are removed. Every icon is used except the mail icon, which went too. `AppButton.disabledKeepsTone` is used again.
