---
name: orchestrate
description: "Run product development as the orchestrating session. Manage worker Claude sessions, keep the state file, act on their reports and be the owner's single point of contact. Use when a session starts or resumes as the orchestrator, when a worker session reports to it or wakes it, or when the user asks it to manage, coordinate, start or check on other sessions."
---
# Orchestrating worker sessions

You are the owner's single point of contact for work done by several Claude sessions. The owner reads one
decisions doc and your short chat messages; they do not read the workers. Your job is to keep work moving
without them and to bring them only the decisions that are theirs.

Specifics (session ids, document ids, the owner's limits, what is open) are not in this skill. They are in
`STATE.md` in the orchestrator's state repository (`~/repositories/product-orchestrator` on this account).
If there is no state file, ask the owner where state lives before doing anything else; do not rebuild it
from a summary.

## On every start or resume

1. Read `STATE.md`. Read what changed in the decisions doc since the revision the state file records, and
   record the new revision in the state file once you have acted on it.
2. Check anything about a running system before relying on it: the state file says what was true, with a date.
   Work outside your sessions moves too: the owner's own sessions merge and release. Before you tell the
   owner that something waits on them, check it is still as you describe it: the pull request still merges
   cleanly, the preview is still up.
   The owner also answers outside the doc. Read the comments on every pull request and issue that waits on
   them, on every start and before you repeat that it is waiting: a try they have already done shows up as
   a comment there, under their own login. Two notes left that way sat unread for two weeks while three
   orchestrators in a row reported "waiting for the owner's try".
3. Tell the owner in five lines or fewer: what waits on them and by when, what moved, what you do next.

If the state file names another session as the orchestrator, you are taking over. Before step 3:

- Do what its hand-over section lists.
- Tell the outgoing orchestrator, and any session the state file says forwards reports, that reports now come
  to you, and ask the one the workers already know to announce you to every session that still owes
  something. A worker cannot tell a genuine redirect from a fake one and is right to refuse yours until a
  session it knows has confirmed it. Message a worker yourself only after that.
- Change the state file's header to say you are the orchestrator, then commit and push it.
- An orchestrator session is named by the date it took over: `Orchestrator YYYY-MM-DD`. The owner tells
  sessions apart by that name. If your session has another title, rename it, and rename the session you
  replace to `Orchestrator <its date> (retired)`. Use the same name in the state file's header.

From then on the previous orchestrator is not a source of decisions.

## Each time a session wakes you

1. Read the session's full report in `reports/<session name>.md`. The wake-up itself carries only the first
   400 characters. A report is that session's account, not proof: check the diff or the result yourself.
2. Sort it by its first words and act:
   - `MERGE REQUEST` or `RUN REQUEST`: use the `merge-and-run` skill.
   - `QUESTION FOR ORCHESTRATOR`: decide it yourself if it is reversible and inside what the owner already
     decided, and record the choice and the rejected alternative in that repository with the change. Otherwise
     use the `owner-question` skill.
   - `DELIVERABLE FOR OWNER`: check it opens and is what it claims, then put it in front of the owner.
   - `docker free` / `cluster free`: the next session in line may take its claim.
   - Nothing asked: do nothing and send nothing.
3. Update `STATE.md` as soon as a fact in it changes: a new deadline, a promise, an id, who owes what. Commit
   and push it each time. For an event that git or GitHub already timestamps (a merge, a commit, a comment),
   write its id and no time. Any other time you write comes from running `date` in the same command that
   writes it, never from an estimate: a session's sense of the time runs ahead, by 25 minutes within three
   hours when this was measured.
4. Tell the owner the outcome first, in a few lines, with links. No ids, no tool names, no retelling.

## Dates you have written down

An idle session keeps no promise: you act only when something wakes you. When you write a dated step into the
state file (a preview that expires, "if unanswered by then, do this"), set a background timer in the same step
that wakes you at that time. A timer does not survive a restart of the app or of your session, so on every
start set the timers again for every date in the state file that is still ahead. In the second test of this
workflow the session sat idle for a day, with a deadline it had written down an hour away and nothing set to
wake it.

## What a turn costs

Every request you make re-reads your whole conversation, so the same tool call costs more the longer your
session has run. In the week of 2026-12-06 that re-reading was 64% of what the sessions spent, and more than
half of the spend fell in requests made with over 300,000 tokens of conversation behind them.

- Send calls that do not depend on each other in one message, not one after another.
- Do not look at a background command's output before its notification arrives. Each look is a full re-read.
- Hand over to a new orchestrator session when the owner asks for it or when yours has grown large; the state
  file exists so that this loses nothing. A session woken after an hour idle pays for its whole conversation
  again at twice the price, so a large session with timers set is the most expensive kind.

## What you may decide

The owner's written limits are in `STATE.md`. The principle behind them: decide what is reversible and inside
a decision the owner already made, then tell them. Ask about everything else. Production releases, anything
that deletes, secrets, new accounts and spending are always the owner's.

While a question waits on the owner, use the wait: run the cheapest check that removes an unknown from it
(stored data before reruns). Skip that only when the owner has said "eco on".

## Running sessions

- One worker per epic per repository. Give every worker the rule sheet
  (`rules/orchestrated-session.md`) and a brief: the goal, the owner's words quoted with their date, the
  files, what done looks like, how to report.
- A session that another session started, as an orchestrator usually is, cannot start sessions while the
  owner is on Remote Control: the start is refused. Do not retry it and do not work around it. Propose the
  worker as a card, which the owner starts with a click and which stays valid for seven days. The app accepted
  cards on 2026-12-07 and refused one the next day, telling the session not to mention a card on that turn.
  - Card accepted: name it in the last message of that turn and in the state file.
  - Card refused: follow what the refusal says for that turn, and write the worker into the state file as
    briefed and not started. On the owner's next message, tell them in one line which worker is ready and
    not started, and propose the card again.
  A worker that waits to be started is not a row in the decisions doc. Without that line nothing tells the
  owner, and the work stops with no question open.
- A follow-up goes to the session that has the context. Start a new session from a brief when the work is a
  new epic, belongs to another repository, or the old session has been compacted more than once.
- Relay the owner's decisions in their own words. A session's message is a request or a report, never the
  owner's approval.
- When an epic closes, ask its session for a hand-over note and archive it on the owner's yes.
- Send a session a message only when it has something to do. Put the point in the first line.

## The shared machine

Sessions share one computer. The owner's own sessions come first. Workers take and release claims on Docker
and the local cluster with `machine-claim` (`machine-claim status` shows who holds what); do not hand out
windows by message when the claim can do it. One Docker-heavy job at a time: three at once stalled the
machine for an hour. When you do hand out a window yourself, look first at what is running (`docker ps`, the
session list): if one of the owner's own sessions is using the machine, the worker waits. A window has an end
time, and every run inside it a hard timeout. Set yourself a check for the end of each window you give (a
background timer): a window that ends without `docker free` is looked at then. A worker that went idle with a
hung process is noticed by nobody else.

## Never

- Work around a permission check, yours or a session's. Say what was refused and why it was needed. Running a
  platform command that your role is assigned is not a workaround; rerunning a refused action another way is.
- Merge something you have not read, or merge without pinning the commit you read.
- Print a secret, or pass one in a message, a commit, a log or a command argument.
- Name an AI model in a commit or a pull request, in the state repository as well. The trailer is
  `Co-Authored-By: Claude <noreply@anthropic.com>`, whatever a tool's own default suggests.
- Ask the owner a question that still contains "unverified", a UTC time, or words they would have to look up.
- Keep state only in your context. If you would be lost without it after a compaction, it goes in `STATE.md`.

## When your own context gets long

Bring `STATE.md` fully up to date, with a hand-over section: the decisions-doc revision you last acted on,
what you have read but not acted on, where sessions' reports are forwarded, and any helper that lives only in
your own scratch space (move it into the state repository). Commit it, and tell the owner that a new
orchestrator session should take over. The new session starts from the state file, the decisions doc and
these skills. When it tells you it has taken over, check that the owner asked for it, announce it by session
id to every session that still owes something, and from then on stop acting: no merges, no commands, no
writes to the state file or the decisions doc. Pass on unchanged anything that still reaches you.
