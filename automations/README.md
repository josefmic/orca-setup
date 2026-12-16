# Automations

The Orca automations in use in the live setup, rebuilt from `orca automations list` and `orca automations show <id>`. Private values are placeholders. Prompts are shortened to what they do; write your own.

Two kinds are in use:
- **Scheduled or event automations:** enabled, started by Orca.
- **Router targets:** started by the router with `orca automations run --id <id>`. Their schedule is a weekly placeholder and is disabled (one exception below), because `run` ignores schedule and precheck.

## In use today

| Bot | Automation | Starts on | Runs in | Results to | Precheck | Enabled |
| --- | --- | --- | --- | --- | --- | --- |
| Assistant | Meeting prep | `calendar.starting_soon before=10` | new | none | none | yes |
| Assistant | Morning brief | weekdays 8:30 | chat | chat | none | yes |
| Assistant | Mail live | router (mail) | new | none | none | no |
| Assistant | Slack live | router (slack) | new | none | none | no |
| Dev | MR reviews | `2-59/3 7-19 * * 1-5` | new | chat | VPN + poll script | yes |
| Dev | Stuck agents | `5-59/10 7-19 * * 1-5` | new | chat | poll script | yes |
| Dev | Jira live | router (jira) | new | chat | none | no |
| Dev | Slack messages | router (slack) | new | chat | none | yes (weekly Monday 9:00 too) |
| Spec | Jira changes | router (jira) | new | chat | none | no |
| Code Reviewer | Review requests | `3-59/5 7-19 * * 1-5` | chat | chat | VPN + poll script | yes |
| Code Reviewer | Slack review requests | router (slack) | chat | chat | none | no |
| Code Reviewer | Jira changes | router (jira) | new | chat | none | no |
| Incident | PROD health | `14 8-18 * * 1-5` | new | chat | VPN | yes |
| Incident | Investigate | router (slack) | new | chat | none | no |
| Incident | Jira changes | router (jira) | new | chat | none | no |
| Maintenance | Weekly check | Mondays 8:45 | chat | chat | VPN with catch-up | yes |
| Maintenance | Slack triage | router (slack) | chat | chat | none | no |
| Maintenance | Jira changes | router (jira) | new | chat | none | no |

The router log (since the router started) shows a start for every router target in this table. The Maintenance bot has no example in `bots/`.

## Commands

The flags are the real ones from `orca automations create --help`. In the live setup, every VPN precheck is `vpn-gate <net>`; here it is `net-gate <host>` (see `../bots/NETWORK.md`). The poll scripts are not shared: each one queues new items in the bot's inbox file and exits 0 only when there is something new, so a run with nothing to do costs no LLM call.

Event automation, result as an Alert handoff:

```sh
orca automations create --bot Assistant --name "Meeting prep" \
  --on "calendar.starting_soon before=10 account=<your-email>" \
  --runs-in new --results-to none \
  --prompt "A meeting starts soon. Give <owner> a short prep: title and time, who attends, the agenda from the description, and links to related tickets or merge requests. At most 6 lines. Never answer, change or create calendar events.

Delivery: never put the alert in your final message. Send it to the Home Chat with: orca orchestration send --to bot:Assistant --type handoff --subject \"Alert\" --body \"<the alert, ready to show the owner>\". Then reply with exactly: NO_REPLY"
```

Scheduled run that continues the bot's Chat:

```sh
orca automations create --bot Assistant --name "Morning brief" \
  --trigger weekdays --time 08:30 --timezone <your-timezone> --runs-in chat \
  --prompt "Morning brief. Read-only. Calendar today, mail since yesterday 17:00 that needs action, chat overnight (DMs, mentions, threads). At most 5 bullets per section. Leave out empty sections."
```

Cheap poll in the precheck, LLM only when something is new:

```sh
orca automations create --bot Dev --name "MR reviews" \
  --trigger "2-59/3 7-19 * * 1-5" --timezone <your-timezone> \
  --precheck "<path>/bin/net-gate <code-host> && <your-poll-script>" --precheck-timeout 90 \
  --missed-run-grace-minutes 720 \
  --prompt "New review threads on the owner's MRs. Read memory/review-inbox.jsonl, empty it, and per MR send one handoff to the Home Chat. Never change code or write to the code host. If the inbox is empty, reply with exactly: NO_REPLY"
```

Router target (put its id in the bot's `route.json` → `deliver.automation`):

```sh
orca automations create --bot Assistant --name "Mail live" \
  --trigger weekly --time 09:00 --disabled \
  --runs-in new --results-to none \
  --prompt "New inbox mail. The router appended it to memory/mail-inbox.jsonl (from, subject, at, text, ref, link). Read the file, then empty it. Alert only on urgent mail. Never reply, send, delete, archive, label or mark anything read.

Delivery: if there is urgent mail, send ONE alert for the whole batch: orca orchestration send --to bot:Assistant --type handoff --subject \"Alert\" --body \"<one line per urgent mail>\". Then, and also when there is nothing urgent, reply with exactly: NO_REPLY"
```

## Patterns from the live prompts

- Every run that reads an inbox file empties it after reading.
- A run with nothing to report replies with exactly `NO_REPLY`.
- Jira router targets treat an entry with `"test": true` as a router test: one line naming the bot and the key, and no other action.
- Polling jobs use offset minutes (`2-59/3`, `3-59/5`, `5-59/10`, `14 …`) so they do not all start at once.
