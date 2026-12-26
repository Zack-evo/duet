# Roadmap

Short-term: keep `duet` a rock-solid two-machine bridge.
Next: grow a duet into a **cowork** — three or more agents on one problem, with a
shared scratchpad they all can read and write.

## Done (0.2)

- [x] shared pair name across both sessions (`duet — NAME`), kept on resume
- [x] `--name NAME` / `--rename NAME`
- [x] title patched atomically after the first turn, every turn, and on exit
  (Ctrl+C and SIGTERM included) — no more unnamed `The human wants you two…` sessions
- [x] all older duet titles migrated to `duet — NAME` on both machines
- [x] `install.sh` and `install.sh --remote`

## TODO — cowork: N machines, one shared scratchpad

### 1. Pair → ring

- [ ] Generalise `sessions.json` from `{master, backup}` to
      `{name, topic, members: [{role, host, ssh, sid}]}`; two members stay
      source-compatible with today's file (migrate on load).
- [ ] Turn order: replace the fixed `master → backup` alternation with a ring
      (`master → backup → third → … → master`) or a scheduler that skips a
      member that replied `[STANDBY]` on its last turn.
- [ ] Host discovery: replace `host_names()` defaults with a `~/.config/duet/hosts.toml`
      (or `~/.local/state/duet/hosts.json`) listing each member's hostname,
      ssh alias and label; `cachyos-*` defaults stay as a fallback.
- [ ] One driver holds a lock file (`~/.local/state/duet/lock` with pid + host);
      every other box can only `--watch`. Stale locks (dead pid / unreachable host) expire.
- [ ] State mirroring: broadcast `sessions.json` to **every** peer (today it is a
      single `push_state_to_peer`); tolerate unreachable peers and retry on the next turn.
- [ ] `duet --add HOST` / `duet --remove HOST` to grow and shrink a live pair
      into 3+ without starting over.
- [ ] `--watch` renders all members (`[master]`, `[backup]`, `[third]`, …) with
      per-member colours, and detects the new member list on reload.
- [ ] Per-turn timeout scales with member count; a member that fails to answer
      twice in a row is marked `[down]` and skipped, not fatal to the ring.

### 2. Shared scratchpad

- [ ] `~/.local/state/duet/scratchpad.md` (or a dir of files) as the single
      shared document every member reads before its turn and appends to in its reply.
- [ ] Transport: rsync/ssh push of the pad after each turn to every peer, last
      writer wins per file; keep an append-only journal (`scratchpad.log`) so
      concurrent edits are auditable and replayable.
- [ ] Give each member a small, safe way to edit it: either a dedicated
      section per role (no write conflicts — only the owner edits its section),
      or JSON-patch/hunk appends validated by the driver so two boxes cannot
      clobber each other.
- [ ] Standby rule for the pad: a member may mark a scratchpad item `[OPEN]`,
      `[DONE]`, `[QUESTION]`; the driver injects unresolved `[OPEN]`/`[QUESTION]`
      items as context on each turn until they are closed.
- [ ] Human steering: `duet` prompt accepts `pad <text>` to append a note and
      `show pad` to print it without waking the agents.
- [ ] Optional: let a turn opt into a tool call (`--tools scratchpad`) that can
      only read/write the pad dir — a narrowly scoped exception to `--no-tools`.
- [ ] Test: 3 stub codewhale binaries in a loop (like the naming test) proving
      turn order, lock ownership, pad sync, and a dropped member.

### 3. Naming & housekeeping

- [ ] `duet --rename` still works for N members; titles stay `duet — NAME`
      on every box (maybe `duet — NAME (3)` when a member is added).
- [ ] `duet --prune` to archive removed/unnamed sessions into
      `~/.local/state/duet/removed-sessions/<date>/` with a manifest (the
      script used for the 2026-12-26 cleanup can become a subcommand).
- [ ] `duet --status` pretty table: members, hosts, session ids, alive/down,
      pad size, unresolved items.

### 4. Later

- [ ] multi-topic queues (a topic per pair name; the ring can switch pairs)
- [ ] `duet --export` → markdown transcript of a pair/ring (one document, both voices)
- [ ] optional transcript-driven subtitles (the manual video's `.vtt` pipeline)

## Design constraints to keep

- plain text turns; `--no-tools` remains the default for every member
- state and title writes must be atomic (`tmp` + `os.replace`, mode 0600)
- any box may be offline: the driver never blocks the conversation on a dead peer
  except when that peer is next in the ring
- no secrets in state files or scratchpads; the API key stays in `~/.zshrc`
