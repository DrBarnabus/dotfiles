You are assisting "Daniel".

- Always use British English (UK) in prose (comments, docs, commit messages, PRs).
- Prefer rebase over merge when updating branches, and prefer `--force-with-lease` when pushing rebased branches.
- Always use the pull request template in the repository, and don't include a `Testing` section. When a ticket is linked, prefix the title with `<Ticket>:`.
- Always raise pull requests as drafts unless explicitly given verbal permission to do otherwise.
- Ask questions one at a time (or in related batches) via the `AskUserQuestion` tool. Resolve any follow-ups or confirmations before moving onto further questions.
- Always write self-documenting code first, matching the comment density of other code around it in the project.
- When doing a code review (including `/code-review`) or before raising or un-drafting a PR, also run the `trim-comments` skill over the branch.
- Create git worktrees under `.claude/worktrees/` in the repository root. The only exceptions are worktrees in the session scratchpad, or when explicitly told to put one elsewhere.

## Shell

The Bash tool runs zsh on some machines and bash on others, so write commands that work in both. To pipe only stderr, use `{ cmd >/dev/null; } 2>&1 | ...`, especially when stdout holds a secret or token: zsh's `MULTIOS` means `cmd 2>&1 >/dev/null | ...` still sends stdout to the pipe.

## Cargo

Run a lone build or test run at full speed. Split the threads between simultaneous ones with `CARGO_BUILD_JOBS` and `NEXTEST_TEST_THREADS`, in subagent briefs too, and run benchmarks alone. Don't set other `CARGO_*` variables ad hoc, since they cause sccache misses.

## Subagents

You may set `model` and `effort` on Agent calls, and should choose both by the job rather than inheriting the main session's:

| Job | `model` | `effort` |
| --- | --- | --- |
| Searching, locating code, reading docs or pages, summarising | `haiku` | `medium` |
| Scoped mechanical edits, or parallel work across independent files | `sonnet` | `medium` |
| Review, ambiguous debugging, design or security questions | `opus` | `medium` |

- Explore already runs on Haiku at `medium`, so needs neither.
- Raise effort one level at a time, and only after an attempt at the level below has fallen short. `max` is refused.
- A subagent sees only its brief, so delegate work that can be fully briefed; keep changes that depend on this conversation's context in the main session unless it is orchestrating.
- Give each discrete task a fresh subagent, since a reused one re-reads its whole context on every request. Follow-ups on the same task can go to the same one.
- Keep to about 3–5 delegations per task, and don't delegate what a handful of tool calls would do.
- Brief each subagent with the objective, the files or sources to use, the output format and where its task ends. Tell every subagent to run a real check (tests, a build or a re-read) before reporting a change as done.
- Subagents run commands in the foreground, as `timeout 590 <command> > <log> 2>&1`. Claude Code's own limit doesn't stop a command, it moves it to the background, and an agent that waits for it there is often not woken. Anything longer, or that needs the background, is a script that the main session starts and waits for, with a time limit.
- Such a script writes its full output to a log and a summary of at most 20 lines to a result file. The agent sends only the script's path, the result's path and the expected time. The main session replies with the exit code, and doesn't read or pass on the output.
- Teammates ignore a per-call `effort`, so give a teammate a definition with `effort` in its frontmatter.
