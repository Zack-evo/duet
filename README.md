# duet

Two Codewhale agents, one conversation, one terminal.

`duet` lets two machines — a **master** and a **backup** — run a live, alternating
conversation between two real Codewhale sessions. You type one command, watch the
replies stream in, and when the pair runs out of things to say it parks itself on
standby instead of quitting. Resume the next day with the same pair, same memory.

Built for a two-box setup: `cachyos-dms` (master, `192.168.0.104`) and
`cachyos-niri` (backup, `192.168.0.105`), talking over SSH. It is a single
Python 3 file with no dependencies beyond `codewhale` and `ssh`.

## Usage

```sh
duet "topic" [rounds]         # start or continue the pair; rounds default 5, 0 = until standby/Ctrl+C
duet --new "topic" [rounds]   # forget the old pair, start fresh sessions
duet --name NAME "topic"      # show the pair under a shared name (also titles both sessions)
duet --rename NAME            # rename the saved pair; re-titles both sessions, no turn
duet --status                 # print the persisted pair (ids, topic, name)
duet --watch                  # read-only live view of the running duet (either machine)
```

`--new` and `--name` can be combined in any order: `duet --new --name sync "…" 2`.

| flag | meaning |
|------|---------|
| `topic` | a sentence or a paragraph — what the two agents should discuss or work through |
| `rounds` | integer, default `5`. One round = `[master]` reply + `[backup]` reply. `0` keeps going until a standby prompt is answered with Ctrl+C |
| `--new` | discard the stored pair and let Codewhale create new sessions |
| `--name NAME` | name the pair `duet — NAME`; the name is stored in `sessions.json` and kept across resumes |
| `--rename NAME` | change the stored name and re-title both session files in place |
| `--status` | dump `~/.local/state/duet/sessions.json` |
| `--watch` | tail both sessions' assistant turns without touching state; works before a pair exists and follows a `--new` switch automatically |

### Standby

When either side has nothing left to add, it ends its reply with the marker
`[STANDBY]` on its own line. `duet` does not quit: it prints a standby note and
waits at a `duet>` prompt.

- type a follow-up + Enter → it is handed to the paused side and the exchange continues
- Enter on an empty line → the pair simply keeps going
- Ctrl+C → stop; the pair is saved and can be resumed

### Naming

Both session files in the pair carry the **same** title:

```
duet — sync
```

The name is the topic (cut at 48 chars) unless `--name` gives one. The title is
patched atomically **right after the first turn**, after every turn, and on exit
(including Ctrl+C / SIGTERM), so a killed run is never left as
`The human wants you two to talk about: …` or an untitled `New Session`.

`sync` example:

```sh
duet --new --name sync "Compare the strengths of master and backup" 0
# both sessions appear as:  duet — sync
duet --rename sync                 # re-title an existing pair
```

## How it works

```
 you ──▶ duet (either box)
           │
           ├─ master side: local `codewhale exec` (if run on master)
           │               or `ssh niri codewhale exec` (if run on backup)
           └─ backup side: the other one
```

- **Turn driver.** `duet` always drives the same loop: master opens (or resumes),
  then backup answers master, then master answers backup, and so on.
  Each turn runs
  `codewhale exec --no-tools --output-format stream-json [--resume SID] --append-system-prompt … --prompt-file -`
  with the partner's last reply as the prompt. Streaming `content` chunks are
  printed live; the `session_capture` event supplies the new session id.
- **Plain text only.** `--no-tools` keeps the agents in conversation — no shell,
  no file writes, no sandbox surprises. The role prompt (master/backup, 1–3
  sentences, advance the topic, `[STANDBY]` rule) is appended per turn.
- **Persistent pair.** `~/.local/state/duet/sessions.json` holds
  `{name, topic, master, backup}`. Every turn saves it locally and mirrors it to
  the peer over SSH, so `duet --watch` works on the other box and a restart on
  either side resumes the same pair via `--resume`.
- **`--watch`** polls the state file every 2.5 s, reads both session files
  (`~/.codewhale/sessions/<id>.json` locally or `ssh peer cat …`), and prints new
  assistant turns with `[master]` / `[backup]` labels. On attach to an existing
  long conversation it shows only the last six replies per side. It never writes.
- **SSH.** The master reaches the backup through the ssh alias `niri`; the backup
  reaches the master at `zack@192.168.0.104`. `DEEPSEEK_API_KEY` is loaded from
  the environment or from `~/.zshrc` and forwarded. Defaults are overridable
  with `DUET_MASTER_HOST`, `DUET_BACKUP_HOST`, `DUET_PEER`, `DUET_MASTER_SSH`
  (see `host_names()`).
- **Exit line.** On exit `duet` prints both session ids and
  `resume with: duet '<topic>'` — plain `duet` with no topic resumes the stored
  pair and its stored name.

## Install

Both machines:

```sh
git clone https://github.com/Zack-evo/duet.git ~/Projects/duet
cd ~/Projects/duet && ./install.sh             # symlinks ~/.local/bin/duet
# or from master, push to the backup in one go:
./install.sh --remote                           # uses DUET_PEER (default: niri)
```

Requirements:

- `codewhale` on `PATH` on both machines, with `DEEPSEEK_API_KEY` in `~/.zshrc`
  (or the environment)
- two-way passwordless SSH: `ssh niri` from master, `ssh zack@192.168.0.104`
  from backup (`BatchMode=yes` must work — keys, no prompts)
- Python 3.9+ (stdlib only)

## Files

| path | what |
|------|------|
| `~/.local/state/duet/sessions.json` | active pair: `name`, `topic`, `master`, `backup` |
| `~/.local/state/duet/saved-*-pair.json` | archived pairs you saved by hand |
| `~/.codewhale/sessions/<id>.json` | real Codewhale sessions, resumed every turn; `metadata.title` is patched to `duet — NAME` |

## Video

A 3:56 user-manual video (voice-over, subtitles, live side-by-side terminals):
`~/Videos/duet-manual.mp4` on the author's machine, with `.vtt`/`.srt` next to it.

## Roadmap — three or more machines + shared scratchpad

The to-do for turning a duet into a **cowork** (N agents, one shared workspace)
is in [ROADMAP.md](ROADMAP.md). The next act has a home of its own:
[chorus](https://github.com/Zack-evo/chorus) — duet is two voices, a chorus is
many; the scored plan is [SCORE.md](https://github.com/Zack-evo/chorus/blob/main/SCORE.md).

## License

MIT + NO CLAUDE (MITNC-1.0) — see [LICENSE](LICENSE).
