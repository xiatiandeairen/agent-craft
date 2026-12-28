#!/usr/bin/env bats
# scripts/usage against made-up session records under tests/fixtures/usage;
# every number the tests expect is worked out by hand from them.
bats_require_minimum_version 1.5.0

REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
usage() { "$REPO/skill/scripts/usage" "$@"; }
UF="$REPO/tests/fixtures/usage"
US="$UF/roots/a/-Users-me-proj/s1.jsonl"
# uval <kind> <key=value|-> <dotted.path>: one field of the first matching output line, as JSON
uval() { python3 -c '
import json, sys
kind, sel, path = sys.argv[1:4]
k, _, v = sel.partition("=")
for line in sys.stdin:
    o = json.loads(line)
    if o.get("kind") != kind or (v and str(o.get(k)) != v): continue
    for p in path.split("."): o = o[p]
    print(json.dumps(o, ensure_ascii=False)); sys.exit(0)
sys.exit(4)' "$@"; }

@test "usage: one request written as several lines counts once, with the numbers of its last line" {
  run --separate-stderr usage then-how --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  [[ $(uval segment skill=then-how main.turns <<<"$output") == 1 ]]
  [[ $(uval segment skill=then-how main.usage.claude-test-1.output <<<"$output") == 50 ]]
  [[ $(uval segment skill=agent-deputy main.turns <<<"$output") == 3 ]]
  # a subagent's lines left in the main file are not the main session's
  [[ $(uval segment skill=agent-deputy main.peak_ctx <<<"$output") == 1215 ]]
  [[ $(uval segment skill=agent-deputy main.end_ctx <<<"$output") == 403 ]]
  # the request that makes the Skill call opens the new segment, though the call sits on a later line of it
  [[ $(uval segment skill=agent-deputy main.start_ctx <<<"$output") == 1215 ]]
  [[ $(uval segment skill=agent-deputy start <<<"$output") == '"2026-01-10T10:04:59Z"' ]]
  [[ $(uval segment skill=then-how main.end_ctx <<<"$output") == 1010 ]]
}

@test "usage --session: a subagent's final context plus its last reply is the number the Agent tool reports" {
  run --separate-stderr usage --session "$US"
  [[ $status -eq 0 ]]
  end=$(uval agent id=aaa end_ctx <<<"$output"); last=$(uval agent id=aaa last_output <<<"$output")
  [[ $end -eq 32594 && $((end + last)) -eq 40118 ]]
  [[ $(uval agent id=aaa turns <<<"$output") == 2 ]]
  [[ $(uval agent id=aaa start_ctx <<<"$output") == 5196 ]]
  [[ $(uval agent id=aaa via <<<"$output") == '"agent"' ]]
}

@test "usage --session: agents a workflow started are found, each ending at the size the workflow reports" {
  run --separate-stderr usage --session "$US"
  [[ $status -eq 0 ]]
  wf="$UF/roots/a/-Users-me-proj/s1/workflows/wf_x1.json"; sum=0
  for id in w1 w2; do
    want=$(python3 -c 'import json,sys; print(next(a["tokens"] for a in json.load(open(sys.argv[1]))["workflowProgress"] if a["agentId"]==sys.argv[2]))' "$wf" "$id")
    got=$(uval agent id=$id end_ctx <<<"$output")
    [[ $got -eq $want ]] || { echo "$id: got $got want $want"; return 1; }
    [[ $(uval agent id=$id workflow <<<"$output") == '"wf_x1"' ]]
    sum=$((sum + got))
  done
  [[ $sum -eq $(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["totalTokens"])' "$wf") ]]
}

@test "usage: the comparable number weighs cache writes and reads by the published multipliers, and prints them" {
  run --separate-stderr usage agent-deputy --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  # 8 new + 100 x 1.25 + 200 x 2 + 1612 x 0.1
  [[ $(uval segment skill=agent-deputy main.input_equiv <<<"$output") == 694.2 ]]
  [[ $(uval segment skill=agent-deputy main.usage.claude-test-1.cache_read <<<"$output") == 1612 ]]
  # 4 new + 3000 x 1.25 + 32592 x 2 + 7194 x 0.1, over the three agents of the segment
  [[ $(uval segment skill=agent-deputy agents.input_equiv <<<"$output") == 69657.4 ]]
  [[ $(uval segment skill=agent-deputy agents.usage.claude-test-2.cache_write_1h <<<"$output") == 32592 ]]
  [[ $(uval scan - multipliers.cache_write_5m <<<"$output") == 1.25 ]]
  [[ $(uval scan - multipliers.cache_write_1h <<<"$output") == 2 ]]
  [[ $(uval scan - multipliers.cache_read.claude-test-1 <<<"$output") == 0.1 ]]
}

@test "usage: both ways of calling a skill start a segment, and compactions are counted in the segment they fall in" {
  run --separate-stderr usage then-how agent-deputy --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  [[ $(uval segment skill=then-how form <<<"$output") == '"typed"' ]]
  [[ $(uval segment skill=agent-deputy form <<<"$output") == '"tool"' ]]
  [[ $(uval segment skill=then-how end <<<"$output") == $(uval segment skill=agent-deputy start <<<"$output") ]]
  [[ $(uval segment skill=then-how main.compactions <<<"$output") == 0 ]]
  [[ $(uval segment skill=agent-deputy main.compactions <<<"$output") == 1 ]]
  [[ $(uval segment skill=agent-deputy agents.count <<<"$output") == 3 ]]
  [[ $(uval segment skill=agent-deputy agents.workflow <<<"$output") == 2 ]]
  [[ $(uval segment skill=agent-deputy agents.end_ctx_sum <<<"$output") == 36594 ]]
  # requests made by the three agents: 2 + 1 + 2
  [[ $(uval segment skill=agent-deputy agents.turns <<<"$output") == 5 ]]
}

@test "usage: the peak is the largest request, and what came before the first call or before the period is kept apart" {
  S2="$UF/roots/a/-Users-me-proj/s2.jsonl"
  run --separate-stderr usage want-what --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  # requests of 100, 900 and 300: the peak is neither the first nor the last
  [[ $(uval segment skill=want-what main.start_ctx <<<"$output") == 100 ]]
  [[ $(uval segment skill=want-what main.peak_ctx <<<"$output") == 900 ]]
  [[ $(uval segment skill=want-what main.end_ctx <<<"$output") == 300 ]]
  # a subagent belongs to the segment it started in, here the middle one
  [[ $(uval segment skill=want-what agents.count <<<"$output") == 1 ]]
  [[ $(uval segment skill=sketch-out agents.count <<<"$output") == 0 ]]
  # the request made in 2025, before any call, is before the period: its segment is not printed
  [[ $(grep -c 's2.jsonl' <<<"$output") -eq 2 ]]
  run --separate-stderr usage want-what --since 2025-01-01 --root "$UF/roots/a"
  [[ $(grep -c 's2.jsonl' <<<"$output") -eq 3 ]]
  [[ $(uval segment start=2025-12-31T23:00:00Z skill <<<"$output") == null ]]
  [[ $(uval segment start=2025-12-31T23:00:00Z main.turns <<<"$output") == 1 ]]
  run --separate-stderr usage --session "$S2"
  [[ $(uval segment start=2025-12-31T23:00:00Z main.end_ctx <<<"$output") == 50 ]]
}

@test "usage: a call outside the period is left out by its recorded time, not the file's age" {
  run --separate-stderr usage then-how --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  [[ $(uval scan - sessions_matched <<<"$output") == 1 ]]
  ! grep -q 'old.jsonl' <<<"$output"
  run --separate-stderr usage then-how --since 2024-01-01 --root "$UF/roots/a"
  [[ $(uval scan - sessions_matched <<<"$output") == 2 ]]
  # that older record does not split its cache writes: all 70 count as 5-minute ones, and the scan line says so
  [[ $(uval segment start=2025-01-01T00:00:00Z main.usage.claude-test-1.cache_write_5m <<<"$output") == 70 ]]
  [[ $(uval segment start=2025-01-01T00:00:00Z main.input_equiv <<<"$output") == 94.5 ]]
  [[ $(uval scan - cache_split_assumed <<<"$output") == 1 ]]
}

@test "usage: the last line says what was scanned and what was skipped, and a folder given twice is scanned once" {
  run --separate-stderr usage then-how --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  [[ $(tail -1 <<<"$output" | uval scan - kind) == '"scan"' ]]
  [[ $(uval scan - sessions_scanned <<<"$output") == 3 ]]
  [[ $(uval scan - bad_lines <<<"$output") == 1 ]]
  uval scan - skipped <<<"$output" | grep -q 'agent-empty.jsonl'
  ln -s "$UF/roots/a" "$BATS_TEST_TMPDIR/again"
  run --separate-stderr usage then-how --since 2026-01-01 --root "$UF/roots/a" --root "$BATS_TEST_TMPDIR/again"
  [[ $(uval scan - sessions_scanned <<<"$output") == 3 ]]
  [[ $(uval segment skill=then-how main.turns <<<"$output") == 1 ]]
  [[ $(grep -c '"kind": "segment"' <<<"$output") -eq 2 ]]
}

@test "usage: a missing folder, no match and a wrong call each say why, with the exit codes --help lists" {
  run usage then-how --since 2026-01-01 --root "$BATS_TEST_TMPDIR/nowhere"
  [[ $status -eq 1 ]]
  grep -q 'nowhere' <<<"$output"
  run --separate-stderr usage no-such-skill --since 2026-01-01 --root "$UF/roots/a"
  [[ $status -eq 0 ]]
  [[ $(uval scan - sessions_matched <<<"$output") == 0 ]]
  grep -q 'no-such-skill' <<<"$stderr"
  # a session that cannot be read is skipped with the reason; the rest is still reported
  mkdir -p "$BATS_TEST_TMPDIR/r/-p"
  cp "$US" "$BATS_TEST_TMPDIR/r/-p/ok.jsonl"; cp "$US" "$BATS_TEST_TMPDIR/r/-p/locked.jsonl"; chmod 000 "$BATS_TEST_TMPDIR/r/-p/locked.jsonl"
  run --separate-stderr usage then-how --since 2026-01-01 --root "$BATS_TEST_TMPDIR/r"
  chmod 600 "$BATS_TEST_TMPDIR/r/-p/locked.jsonl"
  [[ $status -eq 0 ]]
  [[ $(uval scan - sessions_matched <<<"$output") == 1 ]]
  uval scan - skipped <<<"$output" | grep -q 'locked.jsonl'
  run usage --session "$BATS_TEST_TMPDIR/r/-p/gone.jsonl"
  [[ $status -eq 1 ]]
  grep -q 'gone.jsonl' <<<"$output"
  run usage
  [[ $status -eq 3 ]]
  run usage --help
  [[ $status -eq 0 ]]
  grep -q '退出码' <<<"$output"
}

# urec <file> <days ago>: a session that called then-how that many days ago and made one request
urec() { mkdir -p "$(dirname "$1")"; python3 -c '
import json, sys
from datetime import datetime, timedelta, timezone
at = (datetime.now(timezone.utc) - timedelta(days=float(sys.argv[1]))).strftime("%Y-%m-%dT%H:%M:%S.000Z")
print(json.dumps({"type": "user", "timestamp": at, "message": {"role": "user", "content": "<command-name>/then-how</command-name>"}}))
print(json.dumps({"type": "assistant", "timestamp": at, "message": {"id": sys.argv[2], "model": "claude-test-1", "content": [], "usage": {"input_tokens": 1, "output_tokens": 1}}}))' "$2" "$1" > "$1"; }

@test "usage: the period is the last 30 days unless --days says otherwise" {
  r="$BATS_TEST_TMPDIR/r"
  for d in 5 29 31 60; do urec "$r/-p/d$d.jsonl" $d; done
  run --separate-stderr usage then-how --root "$r"
  [[ $status -eq 0 ]]
  [[ $(uval scan - sessions_matched <<<"$output") == 2 ]]
  grep -q 'd29.jsonl' <<<"$output"
  ! grep -q 'd31.jsonl' <<<"$output" || return 1
  run --separate-stderr usage then-how --days 10 --root "$r"
  [[ $(uval scan - sessions_matched <<<"$output") == 1 ]]
  run --separate-stderr usage then-how --days 90 --root "$r"
  [[ $(uval scan - sessions_matched <<<"$output") == 4 ]]
  run --separate-stderr usage then-how --days 0 --root "$r"
  [[ $(uval scan - sessions_matched <<<"$output") == 0 ]]
}

@test "usage: without --root it scans the main projects folder and every account's, a linked one once" {
  h="$BATS_TEST_TMPDIR/home"; acc="$h/.local/share/claude-accounts"
  urec "$h/.claude/projects/-p/main.jsonl" 1
  urec "$acc/one/projects/-p/one.jsonl" 1
  urec "$acc/two/projects/-p/two.jsonl" 1
  mkdir -p "$acc/linked"; ln -s "$h/.claude/projects" "$acc/linked/projects"
  HOME="$h" run --separate-stderr usage then-how
  [[ $status -eq 0 ]]
  [[ $(uval scan - sessions_scanned <<<"$output") == 3 ]]
  uval scan - roots <<<"$output" | grep -qF "\"$h/.claude/projects\""
  for f in main one two; do [[ $(grep -c "/$f.jsonl" <<<"$output") -eq 1 ]] || { echo "$f"; return 1; }; done
}

@test "usage: a session forked from another adds only what happened after the fork" {
  r="$BATS_TEST_TMPDIR/r"; mkdir -p "$r/-p"
  # z is the original; a, made later, starts with a copy of it and goes on; b is nothing but a copy
  python3 - "$r/-p" <<'PY'
import json, os, sys, time
d = sys.argv[1]
def call(at): return {"type": "user", "timestamp": at, "message": {"role": "user", "content": "<command-name>/then-how</command-name>"}}
def req(i, at, n): return {"type": "assistant", "timestamp": at, "message": {"id": i, "model": "claude-test-1", "content": [], "usage": {"input_tokens": n, "output_tokens": 1}}}
def put(name, rows):
    os.makedirs(os.path.dirname(f"{d}/{name}"), exist_ok=True)
    with open(f"{d}/{name}", "w") as f: f.writelines(json.dumps(x) + "\n" for x in rows)
    time.sleep(0.05)
t = "2026-01-01T00:00:0%dZ"
old = [call(t % 0), req("m1", t % 1, 10), {"type": "user", "isCompactSummary": True, "timestamp": t % 2, "message": {"role": "user", "content": "x"}}, req("m2", t % 3, 20)]
sub = [req("s1", t % 2, 100)]
put("z.jsonl", old); put("z/subagents/agent-k.jsonl", sub)
put("a.jsonl", old + [req("m3", t % 5, 40)]); put("a/subagents/agent-k.jsonl", sub); put("a/subagents/agent-new.jsonl", [req("s2", t % 6, 200)])
put("b.jsonl", old); put("b/subagents/agent-k.jsonl", sub)
# the same id at another time is another request
put("c.jsonl", [call(t % 7), req("m1", t % 8, 80)])
PY
  run --separate-stderr usage then-how --since 2026-01-01 --root "$r"
  [[ $status -eq 0 ]]
  z="session=$(cd "$r/-p" && pwd -P)/z.jsonl"; a="${z%z.jsonl}a.jsonl"
  [[ $(uval segment "$z" main.input_equiv <<<"$output") == 30.0 ]]
  [[ $(uval segment "$z" main.compactions <<<"$output") == 1 ]]
  [[ $(uval segment "$z" main.copied_turns <<<"$output") == 0 ]]
  [[ $(uval segment "$z" agents.input_equiv <<<"$output") == 100.0 ]]
  [[ $(uval segment "$a" main.input_equiv <<<"$output") == 40.0 ]]
  [[ $(uval segment "$a" main.turns <<<"$output") == 1 ]]
  [[ $(uval segment "$a" main.compactions <<<"$output") == 0 ]]
  [[ $(uval segment "$a" main.copied_turns <<<"$output") == 2 ]]
  [[ $(uval segment "$a" agents.count <<<"$output") == 1 ]]
  [[ $(uval segment "$a" agents.input_equiv <<<"$output") == 200.0 ]]
  ! grep -q '/b.jsonl' <<<"$output" || return 1
  [[ $(uval segment "${z%z.jsonl}c.jsonl" main.input_equiv <<<"$output") == 80.0 ]]
  # b is a copy, so it is no session of its own; 2 + 2 of the main ones and 1 + 1 of the subagents' were left out
  [[ $(uval scan - sessions_matched <<<"$output") == 3 ]]
  [[ $(uval scan - copied_turns <<<"$output") == 6 ]]
  # one session asked for by itself is reported whole
  run --separate-stderr usage --session "$r/-p/a.jsonl"
  [[ $(uval segment skill=then-how main.input_equiv <<<"$output") == 70.0 ]]
}

@test "usage: a period written wrong, or given twice, is refused with the reason and exit 3" {
  run usage then-how --since 2026/01/01 --root "$UF/roots/a"
  [[ $status -eq 3 ]]
  grep -q 'YYYY-MM-DD：2026/01/01' <<<"$output"
  run usage then-how --since 2026-01-01 --days 3 --root "$UF/roots/a"
  [[ $status -eq 3 ]]
  grep -q -- '--since 和 --days' <<<"$output"
  run usage then-how --session "$US"
  [[ $status -eq 3 ]]
}

@test "usage: cache reads are weighed by the model's own multiplier, and the scan line says which was used" {
  r="$BATS_TEST_TMPDIR/r"; mkdir -p "$r/-p"
  python3 -c '
import json
print(json.dumps({"type": "user", "timestamp": "2026-01-01T00:00:00Z", "message": {"role": "user", "content": "<command-name>/then-how</command-name>"}}))
for i, m in enumerate(["claude-fable-5-2", "claude-opus-5-6[1m]", "claude-sonnet-5-5-20260101", "claude-opus-5"]):
    print(json.dumps({"type": "assistant", "timestamp": "2026-01-01T00:00:0%dZ" % (i + 1), "message": {"id": m, "model": m, "content": [], "usage": {"input_tokens": 1, "cache_read_input_tokens": 1000, "output_tokens": 1}}}))' > "$r/-p/x.jsonl"
  run --separate-stderr usage --session "$r/-p/x.jsonl"
  [[ $status -eq 0 ]]
  # 4 new + 1000 x 0.025 + 1000 x 0.05 + 1000 x 0.05 + 1000 x 0.1
  [[ $(uval segment skill=then-how main.input_equiv <<<"$output") == 229.0 ]]
  [[ $(uval scan - multipliers.cache_read <<<"$output") == '{"claude-fable-5-2": 0.025, "claude-opus-5": 0.1, "claude-opus-5-6[1m]": 0.05, "claude-sonnet-5-5-20260101": 0.05}' ]]
}
