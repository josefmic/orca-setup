# How sessions flow

How events, bots, chats and workers connect in the live setup these examples come from.

```
Slack / Jira / Gmail
        |
     router  -- one Haiku call per event, by each bot's route.json
        |
  append to <bot>/memory/<inbox>.jsonl, wait delaySeconds
        |
  orca automations run --id <automation>
        |
  run chat "<automation> run <n>"  -- reads the inbox, empties it
        |
        +-- results-to chat --> the bot's Chat
        +-- results-to none --> NO_REPLY; a real alert goes as
        |                      handoff "Alert" --> Home Chat --> owner
        +-- code work --> bot-workspace (from Home Chat)
                             --> workspace under the bot
                             --> worker with --keep-open
```

## Router to bot

- `dispatch.js` reads every bot's `route.json`, sorts by `priority`, and asks Haiku the bots' questions. The first bot that answers yes gets the event.
- `deliver.js` appends the event as one JSON line to the bot's inbox file. It waits `delaySeconds` per automation, so a burst of events becomes one run.
- Then it starts the bot's automation with `orca automations run --id <id>`. `run` bypasses the automation's schedule and precheck, so most router targets keep their schedule disabled and run only when the router starts them.
- In the live setup, a route with `"vpn": [...]` is started only when that VPN is up. Otherwise the router writes a catch-up marker, and a launchd job (`vpn-watch`, every 60 s) starts the automation when the VPN is back. The shared router replaces this with a route `precheck` and has no catch-up.
- Each run's prompt says: read the inbox file, then empty it.

## Run chats and the Home Chat

- A bot has one Home Chat. An automation with `--runs-in new` starts a new chat per run, titled "<automation> run <n>" (for example "Mail live run 21", "Meeting prep run 29").
- Mail live, Slack live and Meeting prep run with `--results-to none`. A run with nothing urgent ends with exactly `NO_REPLY` and shows nothing.
- A real alert goes to the Home Chat: `orca orchestration send --to bot:Assistant --type handoff --subject "Alert" --body "<the alert>"`. The Home Chat posts the body to the owner as its final message.
- Other bots run with `--results-to chat`, so the result lands in the bot's Chat. Morning brief, Review requests and Weekly check use `--runs-in chat` and continue the bot's Chat instead of opening a new one.

## Workers via bot-workspace

- Code work gets its own workspace, made only with `bin/bot-workspace`.
- Only the Home Chat creates workspaces. From any other chat, `bot-workspace` hands the same command to the Home Chat with `orca orchestration send --to bot:<bot> --chat <home> --type handoff`.
- It starts the worker with `orca orchestration worker-start --worktree new-child --keep-open`, then calls `worker-keep-open` until the worker is retained, so its chat stays open after it reports.
- It links the issue (`orca reference add`) and the MR (`orca worktree set --gitlab-mr`), and prints the workspace's `bot` to check.

## Bot to bot: Spec to Dev

- Spec writes the spec in a worktree under Spec, commits it on the branch, and sends `orca orchestration send --to bot:Dev --type handoff` with the ticket link, branch and what is decided. Spec then stops its session there.
- Dev takes it over: it removes Spec's worktree, keeps the branch and commits, and recreates the workspace under Dev with `bot-workspace`, which starts Dev's worker.
- A ticket's worktree always sits under the bot that does its current work.

## Workers vs subagents

- A worker (a workspace with its own tab) is only for code on a branch.
- A one-off job with no branch (a lookup, an approved merge, a pipeline job, a script outside any repo) runs as a subagent of the bot's own session, with no tab.
- The bot removes a worker's workspace once its MRs are merged or it changed no repo.

## Dependency install in the background

- Each repo's Orca setup hook (`hookSettings.scripts.setup`) runs `bin/worktree-setup.sh` in every new workspace.
- It copies the main checkout's `.env*` files into the workspace, then starts `pnpm install --frozen-lockfile` or `npm ci` detached. The setup tab closes at once, so the agent chat is the first tab.
- While the install runs, the lock file `$(git rev-parse --git-dir)/orca-setup-running` exists. The log is `orca-setup.log` next to it.
- Before the first install, build, test or dev server, an agent waits: `while [ -e "$(git rev-parse --git-dir)/orca-setup-running" ]; do sleep 5; done`

## Lessons

- Never run `orca worktree set --no-parent` on a bot's workspace. It loses the bot owner, and `worktree set` cannot restore it. Keep the workspace under the bot and open a chat in it.
- The sidebar lists a workspace under the chat that created it. When that chat closes, the workspace drops out of the sidebar. Create long-lived workspaces from the Home Chat.
- Every bot workspace has its own open agent chat, not only a console. Start every worker with `--keep-open`. A worker that needs a second repo creates a workspace there with `bot-workspace`; it never `cd`s into another repo.
- `orca worktree set --parent-worktree` does not change which bot a workspace shows under. Only re-creating it from the new bot's session does.
