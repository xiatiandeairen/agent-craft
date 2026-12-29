#!/usr/bin/env bats
# scripts/check on a skill that is a whole repository, and on the same files one level down.

CHECK="$BATS_TEST_DIRNAME/../skill/scripts/check"

setup() {
  export HOME="$BATS_TEST_TMPDIR/home"; mkdir -p "$HOME"
  S="$BATS_TEST_TMPDIR/repo/demo"; make_skill "$S"
}
make_skill() {
  mkdir -p "$1/evals" "$1/lib" "$1/docs"
  printf -- '---\nname: demo\ndescription: d\n---\n\n# Demo\n' > "$1/SKILL.md"
  echo '{"skill_name": "demo", "evals": [], "note": "none yet"}' > "$1/evals/evals.json"
  { echo '# Demo'; echo '[more](docs/more.md)'; for i in $(seq 120); do echo "line $i"; done; } > "$1/README.md"
  echo more > "$1/docs/more.md"; echo x > "$1/LICENSE-MIT"
}

@test "check: files a repository keeps for people are not faults of the skill at its root" {
  git -C "$S" init -q
  run "$CHECK" "$S"
  [ "$status" -eq 0 ]
  ! grep -qE '^(FAIL|WARN)' <<<"$output"
}

@test "check: the same files inside a larger repository still are" {
  git -C "$BATS_TEST_TMPDIR/repo" init -q
  run "$CHECK" "$S"
  [ "$status" -eq 1 ]
  grep -q '^FAIL 读正文·目录 .*LICENSE-MIT' <<<"$output"
  grep -q '^FAIL 读正文·篇幅 .*README.md' <<<"$output"
}

@test "check: at a repository root, a stray document and a dead link in the README are still reported" {
  git -C "$S" init -q; echo rules > "$S/style.md"; echo '[gone](docs/gone.md)' >> "$S/README.md"
  run "$CHECK" "$S"
  [ "$status" -eq 1 ]
  grep -q '^FAIL 读正文·目录 .*style.md' <<<"$output"
  grep -q '^FAIL 读正文·链接 .*docs/gone.md' <<<"$output"
}

@test "check: a repository file that SKILL.md sends the agent to is checked like any other" {
  git -C "$S" init -q; echo 'See [README](README.md).' >> "$S/SKILL.md"
  run "$CHECK" "$S"
  [ "$status" -eq 1 ]
  grep -q '^FAIL 读正文·篇幅 .*README.md' <<<"$output"
}
