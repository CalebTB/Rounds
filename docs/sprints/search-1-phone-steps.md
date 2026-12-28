### Steps on real phones · Search piece 1

Search piece 1 gives a group with Rounds+ one search for its chats, events and places, from a magnifying glass on the Events tab and in the crew chat. A group without Rounds+ has no search and nothing in its place. The tests prove the rules on the server and in the app, every screen has its goldens, light and dark, and the close ran the app's own search and chat reads against a real local server. No line below has been run on a phone. These steps cover what only phones show: the keyboard, Rounds+ starting and ending live, how the motions feel, and a chat opened thousands of messages back.

The steps come from the notes of Parts B and C (`search-1-part-b.md`, `search-1-part-c.md`), in the order that is quickest to walk. One iPhone does nearly all of it, in about fifteen minutes; steps 4.5 and 5.7 want a second phone or simulator.

**Before you start**

1. A build of `dev` with this close merged, against staging. Below you are Sam, in The Usuals with Jordan.
2. Staging's test switch is on (`docs/RELEASES.md`, "Staging, before the first test"). In the SQL editor, as a member, `select public.set_test_plus('<group id>', 'active');` gives the group Rounds+ and `'lapsed'` ends it. Start with it off.
3. A second group that Sam is in and that never had Rounds+.
4. The Usuals needs an event with a name and a place you know, one with an address, and a few messages in an event's chat. Below, the word to search for is "lake"; any word you know is in an event, a message and a place will do.
5. **A year of chat,** for steps 3 and 5. Run this once in the SQL editor, on the day you walk the steps. It adds 2,900 messages to the crew chat, three hours apart, from everyone in the group. Nobody gets a notification for them, and they are not marked unread.

   ```sql
   insert into public.group_messages (group_id, user_id, kind, body, created_at)
   select g.id, g.people[1 + n % cardinality(g.people)], 'text',
          case when n = 1 then 'Pelican spotted at the jetty' else 'Old message ' || n end,
          now() - interval '364 days' + n * interval '3 hours'
     from (select '<group id>'::uuid as id,
                  array(select m.user_id from public.memberships m
                         where m.group_id = '<group id>' and m.left_at is null) as people) g,
          generate_series(1, 2900) n;
   ```

6. Do steps 2 to 4 once in dark: Settings, Appearance, Dark, then back to Automatic.

**1. A free group has no search (Done when 3 and 4).**
1. In both groups, with Rounds+ off, open the Events tab: no magnifying glass, and no gap before the "+".
2. Open each crew chat: no glass, and no gap before the bell. Nothing says search or Rounds+.

**2. Rounds+ starts, and search opens (Done when 5, Motion 76).**
1. Leave The Usuals' Events tab open and run `'active'`. The glass pops in before the "+" within a few seconds, without closing Rounds.
2. Switch to the other group: no glass. Switch back: it is there at once, with no pop.
3. Open the crew chat: the glass sits before the bell.
4. On the Events tab, tap the glass. It grows into the search field and the keyboard opens. Tap Cancel: it shrinks back into the glass.

**3. Searching (Done when 1 and 2).**
1. Type one letter: nothing is searched. Type the rest of "lake". Results come in three groups, Events first, three of each, with the word marked. They should be there within a second of your last letter.
2. Type "old" and tap Show all under Messages: twenty show, with a line saying they are the newest 20. Tap Show fewer: back to three.
3. Type a word nobody has written: it says nothing was found, and names the word.
4. Turn on Airplane Mode and type another word: the offline look shows. Turn it off: the search goes by itself.
5. If The Usuals has a circle Sam isn't in, search for a word from one of its events: it isn't found.

**4. Opening an event or a place.**
1. Search for "lake" and tap an event. Its page opens with "Search" on the back button. Go back: the results are as you left them.
2. Tap a place. A sheet shows Directions and the latest event there. Directions opens the maps app.
3. Tap the latest event in the sheet: it opens, and Back returns to the results.
4. Tap a message from an event's chat. That chat opens on it, with the event's name under "Chat". Back returns to the results.
5. Search for a message, delete it from another phone, then tap it. A toast says it isn't there anymore and the results stay.

**5. A message from a year ago (Done when 6, Motion 77).**
1. In the crew chat, tap the glass. This time messages come first. Search for "pelican" and tap the message.
2. The crew chat slides in already on it, nearly a year back. A ring lights round it and fades, and a round arrow pops in at the bottom.
3. Scroll up and down for a while. More messages load both ways and nothing jumps.
4. Tap the arrow. The chat crossfades to today and the arrow goes.
5. Go back twice, to the results and then to the crew chat: each is as you left it.
6. Open the pelican message again, type something and send it. The chat goes to today and your message is there.
7. From the crew chat, search for "pelican", tap the message and tap Cancel straight away, before it opens. Then have someone else write in the crew chat: their message shows as usual. (This went wrong until the close fixed it.)
8. Open the pelican message once more, turn on Airplane Mode and tap the arrow. The phone's own copy of the newest messages shows, or a toast with Try again. Turn Airplane Mode off.

**6. Rounds+ ends (Done when 3).**
1. Open search, type "lake" and leave the results up. Run `'lapsed'`. Search closes by itself, says nothing, and the glass is gone.
2. The crew chat has no glass either.
3. Run `'active'`, open a found message, then run `'lapsed'` while the chat is open. The chat stays. Go back: search closes too.

**7. Small phones, big text, Reduce Motion (Done when 7).**
1. Set the text size to the largest, on the smallest phone you have. In search, Cancel sits over the field and nothing is cut. In the crew chat, back, the glass and the bell are whole and easy to hit; a long group name is cut.
2. Turn on Reduce Motion (Settings, Accessibility, Motion). Search fades in with no growing, and a found message's ring only fades.
3. Turn on VoiceOver and search: it says what came, or that nothing did.

**Afterwards,** to take the year of chat away again: `delete from public.group_messages where group_id = '<group id>' and (body like 'Old message %' or body = 'Pelican spotted at the jetty');`

**What to tell me afterwards**

- Anything that looked wrong, by step number.
- Whether results came within a second on your own connection (3.1).
- Which of the defaults in `docs/handoff/open-questions.md`, under Search piece 1, you want changed.
