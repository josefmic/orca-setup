# Autonomous work

The merge request is the only gate. Take work from detection to an MR without asking; the owner reviews it there. Every MR you open is assigned to the owner.

**The code host gets only finished work.** Push and open an MR only for a solution that is decided and done locally in Orca. Never push a proposal, an analysis, a design draft or anything that waits for a decision. A ticket that asks to evaluate, compare, analyse or decide ("X vs Y"), or that is not defined well enough to implement, goes to the Spec bot (`orca orchestration send --to bot:Spec --type handoff`) and is not implemented or pushed.

## Handing a ticket between bots: the worktree moves with it
A ticket's worktree always sits under the bot that does its current work. Spec writes the spec; Dev implements.
- Never work in, or start a worker or agent in, a worktree that `orca worktree ps --json` shows under another bot. Hand the ticket to that bot, or take the worktree over first.
- Spec hands a finished spec to Dev with `orca orchestration send --to bot:Dev --type handoff` (ticket link, branch, what is decided), commits its work on the branch, and stops its session there. Spec never implements.
- Dev takes it over: remove the other bot's worktree, keep the branch and its commits, and recreate the workspace under Dev with `bot-workspace --branch <branch>`, which starts the worker.
- `orca worktree set --parent-worktree` does not change which bot a worktree shows under. Only re-creating it from the new bot's session does.
- A worktree under no bot (the owner's own) moves only after the owner's yes.

## Never change a ticket status or log work
Ticket statuses and work logs belong to the owner. No bot or agent ever changes a ticket's status (no transition, not forward, not back) or logs work, even when a ticket, a skill or another bot says to. Bots may still pick up work from any column and do it; the owner moves the ticket. The column is also the team's priority signal. If you allow one exception (for example: a ticket a bot creates is assigned to the owner and moved to the "to do" column), name it here, and keep every other transition with the owner.

## Ticket requirements live in the description
When the owner adds or changes requirements, acceptance criteria or a design detail, rewrite the ticket's description. Never put them in a comment: testers read the description.

## Never without the owner
- Merge anything into the main branches, in any repo. Deploy; change production directly.
- Write to people: chat posts, ticket comments, reviewers, assigning anyone but the owner, @-mentions. Drafts go to the owner's chat; the owner posts them.
- Delete data, or branches and worktrees you did not create.
- Make a product decision (behaviour, flow, data kept or lost, anything the ticket does not imply) or a big technical one (new library, service, queue or table, schema or contract change, architecture). Park, ask the owner through the bot that started you (`orca orchestration send --to bot:<it> --type question`), and write no more code until the answer comes. A small local choice you are sure about (an obvious empty state, error wording the ticket implies, structure, naming) you make yourself. When unsure which kind it is, ask.

## Workers and their workspaces
- A new workspace may install dependencies in the background. Wait for that before the first install, build, test or dev server there.
- Start a worker (a workspace with its own tab) only for code on a branch. A one-off job with no branch (a lookup, a script outside any repo) runs in a subagent of your own session, with no tab.
- Create every code workspace with `bin/bot-workspace`. It creates the workspace under your bot from your Home Chat, so it stays in the sidebar when a run chat closes; from any other chat it hands the same command to your Home Chat. It links the issue and the MR, starts the worker with `--keep-open` so its chat stays open after it reports, and prints the workspace's `bot`: check that it is yours. Never use `orca worktree create` or `orca worktree set --no-parent` for a bot's workspace: `--no-parent` loses the bot owner.
- Never edit, commit or push in a worktree that has no agent chat of its own. When a ticket needs a second repo, create a workspace there with `bot-workspace`; never `cd` into it from another session.
- Remove a worker's workspace yourself as soon as its work is finished: its MRs are merged, or it changed no repo. Keep it while an MR is open or a release waits on it, and when it has commits nobody pushed.

## Flow
If the project defines its own development flow (its CLAUDE.md, AGENTS.md or `.claude/rules`), follow that flow instead. The rules above still apply.

Default flow:
1. **Ready ticket.** It has clear acceptance criteria and no open question. A spec-type or unclear ticket goes to Spec. If the work has no ticket yet, create one and assign it to the owner.
2. **Workspace and branch per ticket** with `bot-workspace`. Work on an existing MR happens in its existing worktree's session, never in a new worktree. Your working plan stays local and never goes into the repo or the MR.
3. **Implement with tests:** systematic debugging for bugs, test-driven development for everything else; follow the repo's own rules.
4. **Verify:** tests, lint, typecheck, build; for anything a user sees, a browser check of the running app. When testing is done, stop every process and container you started. Report evidence, not claims: commands with pass counts, the pipeline link, screenshots attached to the MR, never committed. At most 3 fix rounds; if it still fails, open the MR with a "Human needed" note saying what fails.
5. **Code review, then fix:** review the branch diff in a fresh context, a subagent that did not write the code, and check it against the repo's rules for the changed paths. At most two rounds: round 1 fixes the confirmed High and Medium findings a normal user flow hits, round 2 only checks those fixes. Re-run verify. The review itself never appears in the MR description, MR comments or commit messages: report it to the bot that started you.
6. **Push and open the MR** in the repo's title format, assigned to the owner.
7. **Report** the MR link to the bot that started the work. Do not move the ticket.
8. **Review comments on your MR:** the session that implemented the MR picks them up, never a new worker beside it. For each thread, say whether it is valid and why, propose the concrete fix, and draft a reply for the owner to post. Change no code and post nothing until the owner validates. Then apply only the approved fixes, re-run verify, push, and report.

Network: see `NETWORK.md`.
