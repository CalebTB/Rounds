# How reports are handled

Drafted in Sprint 15 for Caleb to decide. App Review Guideline 1.2 asks an app with content from its users for four things. Rounds already has the first three:

1. **A way to report:** Report on a person (Crew) and on a chat message (Sprint 9). Both write to `reports`, with the message's words kept even after the chat is cleared. A person can have one open report at a time (Sprint 14.5).
2. **A way to block:** Block on a person. It hides their messages for the person who blocked them.
3. **A way to remove content and people:** `resolve_report` in the dashboard dismisses a report or removes the member from the group. A single message is deleted in the dashboard's table editor; the app has no "remove message" action (Sprint 9's open question).
4. **Timely responses.** This is the part to decide.

## Proposed

- **Who reads them:** Caleb.
- **How fast:** within 24 hours of a report. Faster when it is about a threat or someone's safety.
- **How Caleb hears of one:** today, only by looking at `reports` in the Supabase dashboard. The proposal is a daily look until a nudge is built: an email to the help address when a report arrives. That's a later sprint's work, not this one's.
- **What happens:**
  - dismissed, when nothing breaks the terms;
  - the message deleted, when only it does;
  - the member removed from the group (`member_removed`), when they keep at it or it's serious;
  - for something illegal, the account deleted as well.
- **What the person who reported hears:** nothing in the app today. The help address answers if they write.
- **Reviewer's view:** the App Review notes in `app-store-submission.md` say where Report and Block are, and that reports are read within 24 hours.

The terms page already says: "Someone can report a message or a person to us, and we can remove what breaks that."
