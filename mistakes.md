# Mistakes

Log of verified agent mistakes, newest last. Each entry: date, repo, why it happened, how it was caught, where (file or rule involved), and one generic short fix.

<!-- entry format:
## [YYYY-MM-DD] <repo name>
- Why: ...
- How caught: ...
- Where: ...
- Fix: ...
-->

## [2026-11-22] nxd
- Why: tests+docs todo items were tagged self: up front, then the agent delegated them to background workers mid-implementation without retagging — the list showed self: while subagents did the work.
- How caught: owner saw the mismatch between the todo tags and the agent's "delegating the two describable chunks" message.
- Where: DELEGATE tag semantics (~/agent-setup/global-rules.md); delegate-spawn-gate.sh only enforces delegate:→spawn, not self:→spawn.
- Fix: a chunk a subagent owns is delegate: — retag self:→delegate: in the same todo_write that spawns it; self: means the main agent does it.
