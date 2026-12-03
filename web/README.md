# web

The pages that live on Rounds' domain, drafted in Sprint 11 (decision 1) for
when the domain is bought. Nothing here is hosted yet.

| Page | Served at | What it is |
| --- | --- | --- |
| `terms/index.html` | `<domain>/terms` | Terms and privacy, one page. Settings' "Terms and privacy" row opens it once `WEB_BASE` is set |
| `delete-account/index.html` | `<domain>/delete-account` | How to have your account deleted without the app |

Before hosting, Caleb:

- reads both pages and changes what he wants (they are drafts, not legal advice);
- replaces `HELP_EMAIL` in both with the Help and contact address, the same one that goes in `AppConfig.helpEmail`;
- sets the date at the top of the terms.

The calendar feed moves to `<domain>/ics/<token>.ics` when the domain points at the `ics` function.
