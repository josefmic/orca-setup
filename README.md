# Orca setup

Example rules, bots and scripts for running a small team of Orca bots that take development work on their own up to a merge request, and leave merges, deploys, ticket status, product decisions and messages to people with you.

These are examples to adapt with your agent, not a drop-in setup. Replace every `<placeholder>` and drop what you do not use.

## Folders

- `bots/`: shared rules and example bots.
  - `AUTONOMY.md`: what bots may do alone (up to an MR) and what stays with you (merges, deploys, ticket status, posts to people).
  - `NETWORK.md`: gate automations on network reachability.
  - `SESSIONS.md`: how events, bots, chats and workers connect.
  - `<bot>/SOUL.md`: who the bot is and how it works. `<bot>/route.json`: which Slack, Jira and mail events the router sends to it.
  - Bots: `dev` (implements tickets), `spec` (specs and prototypes), `code-reviewer` (drafts review comments), `assistant` (urgent chat and mail), `incident` (read-only production investigation).
- `bin/`: scripts the bots call.
  - `bot-workspace`: creates a code workspace under the calling bot and starts its worker with `--keep-open`.
  - `net-gate`: exit 0 when every given host or URL answers.
  - `worktree-setup.sh`: repo setup hook that copies `.env*` files and installs dependencies in the background.
- `automations/`: the automations in use, as `orca automations create` commands.

## Router

The router that sends Slack, Jira and Gmail events to these bots by their `route.json` is a separate repo: [orca-router](https://github.com/josefmic/orca-router).

## Start

1. Create a bot in Orca for each role you want.
2. Copy that bot's `SOUL.md` and `route.json` from `bots/` into `~/.orca/bots/<bot>/` and adapt them.
3. Point each bot at `bots/AUTONOMY.md` from its SOUL.md or instructions.
4. Put `bin/` somewhere stable and use those paths in automations and routes.

## What runs today, what is adapted

Copied from the live setup, with names, company details, hosts, IDs and Czech keywords replaced or removed. The workflow is unchanged:
- `bots/AUTONOMY.md`. Project-specific steps (a local test stack, a prototypes repo, private MR and take-over scripts) are left out.
- `bots/<bot>/SOUL.md` for dev, spec, code-reviewer, assistant, incident. They name `memory/` files that are not shared.
- `bots/<bot>/route.json`: questions and prefilters. The live `"vpn": [...]` is replaced by `"precheck"`, which only the shared router reads.
- `bin/worktree-setup.sh`: exact copy.

Changed for sharing, tested only as noted:
- `bin/bot-workspace`: `--issue <URL>` replaces `--jira <KEY|URL>`, and the handoff command uses the script's own path. Tested with `sh -n` and its usage output only.
- `bin/net-gate`: new; the live `vpn-gate` holds private hosts. Tested: a public host exits 0, an unknown host exits 1. No catch-up (see `bots/NETWORK.md`).

Written for sharing from live files and `orca` command output: `bots/SESSIONS.md`, `bots/NETWORK.md`, `automations/README.md`.

Not shared: the poll scripts behind the prechecks, the MR and take-over scripts, `vpn-gate`, `vpn-watch`, the Maintenance bot, and every bot's memory.
