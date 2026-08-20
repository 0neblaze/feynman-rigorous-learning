#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd -P)
INSTALLER="$ROOT/install.sh"
SKILL_SOURCE="$ROOT/skills/feynman-rigorous-learning"
SKILL_NAME="feynman-rigorous-learning"
REAL_MV=$(command -v mv)
TEMP_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/frl-installer-tests.XXXXXX")

cleanup() {
  rm -rf -- "$TEMP_ROOT"
}
trap cleanup EXIT HUP INT TERM

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

assert_file() {
  [ -f "$1" ] || fail "expected file: $1"
}

assert_dir() {
  [ -d "$1" ] || fail "expected directory: $1"
}

assert_absent() {
  [ ! -e "$1" ] && [ ! -L "$1" ] || fail "expected absent path: $1"
}

assert_contains() {
  grep -F -- "$2" "$1" >/dev/null 2>&1 || fail "expected '$2' in $1"
}

expect_failure() {
  output=$1
  shift
  if "$@" >"$output" 2>&1; then
    fail "command unexpectedly succeeded: $*"
  fi
}

make_wrapper_bin() {
  fixture=$1
  command_name=$2
  wrapper_dir=$3
  mkdir -p "$wrapper_dir"
  ln -s "$ROOT/tests/fixtures/$fixture" "$wrapper_dir/$command_name"
}

"$INSTALLER" --help > "$TEMP_ROOT/help.out"
assert_contains "$TEMP_ROOT/help.out" "--from-local"
assert_contains "$TEMP_ROOT/help.out" "--dry-run"

DRY_DEST="$TEMP_ROOT/dry/skills"
mkdir -p "$DRY_DEST"
"$INSTALLER" --from-local "$ROOT" --dest "$DRY_DEST" --dry-run > "$TEMP_ROOT/dry.out"
assert_absent "$DRY_DEST/$SKILL_NAME"
assert_contains "$TEMP_ROOT/dry.out" "Dry run only; no files were changed."

INSTALL_DEST="$TEMP_ROOT/local/skills"
"$INSTALLER" --from-local "$ROOT" --dest "$INSTALL_DEST" > "$TEMP_ROOT/first.out"
assert_file "$INSTALL_DEST/$SKILL_NAME/SKILL.md"
diff -r "$SKILL_SOURCE" "$INSTALL_DEST/$SKILL_NAME" >/dev/null || fail "first installation is incomplete"

expect_failure "$TEMP_ROOT/repeat.out" "$INSTALLER" --from-local "$ROOT" --dest "$INSTALL_DEST"
assert_contains "$TEMP_ROOT/repeat.out" "already installed"
diff -r "$SKILL_SOURCE" "$INSTALL_DEST/$SKILL_NAME" >/dev/null || fail "repeat refusal changed the installation"

printf 'legacy\n' > "$INSTALL_DEST/$SKILL_NAME/legacy-marker"
"$INSTALLER" --from-local "$ROOT" --dest "$INSTALL_DEST" --force > "$TEMP_ROOT/force.out"
BACKUP=$(sed -n 's/^Previous installation backup: //p' "$TEMP_ROOT/force.out")
assert_dir "$BACKUP"
assert_file "$BACKUP/legacy-marker"
assert_absent "$INSTALL_DEST/$SKILL_NAME/legacy-marker"
diff -r "$SKILL_SOURCE" "$INSTALL_DEST/$SKILL_NAME" >/dev/null || fail "forced installation is incomplete"

printf 'rollback\n' > "$INSTALL_DEST/$SKILL_NAME/rollback-marker"
ROLLBACK_BIN="$TEMP_ROOT/rollback-bin"
make_wrapper_bin mv-fail-second.sh mv "$ROLLBACK_BIN"
expect_failure "$TEMP_ROOT/rollback.out" env \
  FRL_TEST_MV_COUNT="$TEMP_ROOT/rollback-count" \
  FRL_TEST_REAL_MV="$REAL_MV" \
  PATH="$ROLLBACK_BIN:$PATH" \
  "$INSTALLER" --from-local "$ROOT" --dest "$INSTALL_DEST" --force
assert_file "$INSTALL_DEST/$SKILL_NAME/rollback-marker"
assert_contains "$TEMP_ROOT/rollback.out" "Restored the previous installation after failure"

LOCK_DEST="$TEMP_ROOT/lock/skills"
mkdir -p "$LOCK_DEST/.$SKILL_NAME.install.lock"
expect_failure "$TEMP_ROOT/lock.out" "$INSTALLER" --from-local "$ROOT" --dest "$LOCK_DEST"
assert_absent "$LOCK_DEST/$SKILL_NAME"
assert_contains "$TEMP_ROOT/lock.out" "Another installation is in progress"

ROOT_DEST_OUTPUT="$TEMP_ROOT/root.out"
expect_failure "$ROOT_DEST_OUTPUT" "$INSTALLER" --from-local "$ROOT" --dest /
assert_contains "$ROOT_DEST_OUTPUT" "Refusing unsafe destination directory"
assert_contains "$ROOT_DEST_OUTPUT" "Failure layer: destination-resolution"
assert_contains "$ROOT_DEST_OUTPUT" "Machine state: no target Skill files were changed"

REAL_DEST="$TEMP_ROOT/symlink-real"
mkdir -p "$REAL_DEST"
ln -s "$REAL_DEST" "$TEMP_ROOT/symlink-destination"
expect_failure "$TEMP_ROOT/symlink-dest.out" "$INSTALLER" --from-local "$ROOT" --dest "$TEMP_ROOT/symlink-destination"
assert_contains "$TEMP_ROOT/symlink-dest.out" "Destination directory is a symbolic link"

ln -s "$SKILL_SOURCE" "$TEMP_ROOT/symlink-source"
expect_failure "$TEMP_ROOT/symlink-source.out" "$INSTALLER" --from-local "$TEMP_ROOT/symlink-source" --dest "$TEMP_ROOT/symlink-source-install"
assert_contains "$TEMP_ROOT/symlink-source.out" "Skill source is a symbolic link"

SPECIAL_SOURCE="$TEMP_ROOT/special-source"
cp -R "$SKILL_SOURCE" "$SPECIAL_SOURCE"
unlink "$SPECIAL_SOURCE/LICENSE"
mkfifo "$SPECIAL_SOURCE/LICENSE"
expect_failure "$TEMP_ROOT/special-source.out" "$INSTALLER" \
  --from-local "$SPECIAL_SOURCE" --dest "$TEMP_ROOT/special-install" --dry-run
assert_contains "$TEMP_ROOT/special-source.out" "Source contains a symbolic link or special file"
assert_absent "$TEMP_ROOT/special-install/$SKILL_NAME"

EQUAL_PARENT="$TEMP_ROOT/equal-source/skills"
mkdir -p "$EQUAL_PARENT"
cp -R "$SKILL_SOURCE" "$EQUAL_PARENT/$SKILL_NAME"
expect_failure "$TEMP_ROOT/equal-source.out" "$INSTALLER" \
  --from-local "$EQUAL_PARENT/$SKILL_NAME" --dest "$EQUAL_PARENT" --force
assert_contains "$TEMP_ROOT/equal-source.out" "Destination must not be inside the source skill directory"
diff -r "$SKILL_SOURCE" "$EQUAL_PARENT/$SKILL_NAME" >/dev/null || fail "equal source/destination check modified the source"
if find "$EQUAL_PARENT" -maxdepth 1 -type d -name "$SKILL_NAME.backup-*" -print | grep -q .; then
  fail "equal source/destination check created a backup"
fi

NESTED_PARENT="$TEMP_ROOT/nested-source/skills"
NESTED_TARGET="$NESTED_PARENT/$SKILL_NAME"
NESTED_SOURCE="$NESTED_TARGET/source-skill"
mkdir -p "$NESTED_TARGET"
cp -R "$SKILL_SOURCE" "$NESTED_SOURCE"
printf 'preserve-target\n' > "$NESTED_TARGET/preserve-marker"
expect_failure "$TEMP_ROOT/nested-source.out" "$INSTALLER" \
  --from-local "$NESTED_SOURCE" --dest "$NESTED_PARENT" --force
assert_contains "$TEMP_ROOT/nested-source.out" "Source skill directory must not be inside the destination skill directory"
diff -r "$SKILL_SOURCE" "$NESTED_SOURCE" >/dev/null || fail "nested source/destination check modified the source"
assert_file "$NESTED_TARGET/preserve-marker"
if find "$NESTED_PARENT" -maxdepth 1 -type d -name "$SKILL_NAME.backup-*" -print | grep -q .; then
  fail "nested source/destination check created a backup"
fi

TARGET_LINK_DEST="$TEMP_ROOT/target-link/skills"
mkdir -p "$TARGET_LINK_DEST" "$TEMP_ROOT/target-link-real"
ln -s "$TEMP_ROOT/target-link-real" "$TARGET_LINK_DEST/$SKILL_NAME"
expect_failure "$TEMP_ROOT/target-link.out" "$INSTALLER" --from-local "$ROOT" --dest "$TARGET_LINK_DEST" --force
assert_contains "$TEMP_ROOT/target-link.out" "Destination is a symbolic link"

MISSING_DEP_DEST="$TEMP_ROOT/missing-dependency"
mkdir -p "$MISSING_DEP_DEST" "$TEMP_ROOT/empty-path"
expect_failure "$TEMP_ROOT/missing-dependency.out" env PATH="$TEMP_ROOT/empty-path" \
  /bin/sh "$INSTALLER" --dest "$MISSING_DEP_DEST" --dry-run
assert_contains "$TEMP_ROOT/missing-dependency.out" "Required command not found: curl"

MAP_HOME="$TEMP_ROOT/home"
mkdir -p "$MAP_HOME"
MAP_HOME_PHYSICAL=$(CDPATH= cd -- "$MAP_HOME" && pwd -P)
for mapping in \
  "universal:.agents/skills" \
  "claude-code:.claude/skills" \
  "codex:.codex/skills" \
  "github-copilot:.copilot/skills" \
  "opencode:.config/opencode/skills"
do
  agent=${mapping%%:*}
  relative=${mapping#*:}
  HOME="$MAP_HOME" "$INSTALLER" --from-local "$ROOT" --agent "$agent" --scope user --dry-run > "$TEMP_ROOT/map-user-$agent.out"
  assert_contains "$TEMP_ROOT/map-user-$agent.out" "Destination: $MAP_HOME_PHYSICAL/$relative/$SKILL_NAME"
done

PROJECT_ROOT="$TEMP_ROOT/project"
mkdir -p "$PROJECT_ROOT"
PROJECT_ROOT_PHYSICAL=$(CDPATH= cd -- "$PROJECT_ROOT" && pwd -P)
for agent in universal codex github-copilot opencode; do
  (cd "$PROJECT_ROOT" && "$INSTALLER" --from-local "$ROOT" --agent "$agent" --scope project --dry-run) > "$TEMP_ROOT/map-project-$agent.out"
  assert_contains "$TEMP_ROOT/map-project-$agent.out" "Destination: $PROJECT_ROOT_PHYSICAL/.agents/skills/$SKILL_NAME"
done
(cd "$PROJECT_ROOT" && "$INSTALLER" --from-local "$ROOT" --agent claude-code --scope project --dry-run) > "$TEMP_ROOT/map-project-claude.out"
assert_contains "$TEMP_ROOT/map-project-claude.out" "Destination: $PROJECT_ROOT_PHYSICAL/.claude/skills/$SKILL_NAME"

ARCHIVE_ROOT="$TEMP_ROOT/archive-source/repository-commit"
mkdir -p "$ARCHIVE_ROOT/skills"
cp -R "$SKILL_SOURCE" "$ARCHIVE_ROOT/skills/$SKILL_NAME"
printf 'must-not-be-extracted\n' > "$ARCHIVE_ROOT/outside.txt"
GOOD_ARCHIVE="$TEMP_ROOT/good.tar.gz"
(cd "$TEMP_ROOT/archive-source" && tar -czf "$GOOD_ARCHIVE" repository-commit)
REMOTE_BIN="$TEMP_ROOT/remote-bin"
make_wrapper_bin curl-copy-archive.sh curl "$REMOTE_BIN"
REMOTE_DEST="$TEMP_ROOT/remote/skills"
FRL_TEST_ARCHIVE="$GOOD_ARCHIVE" PATH="$REMOTE_BIN:$PATH" \
  "$INSTALLER" --dest "$REMOTE_DEST" --ref v1.0.0 > "$TEMP_ROOT/remote.out"
diff -r "$SKILL_SOURCE" "$REMOTE_DEST/$SKILL_NAME" >/dev/null || fail "archive installation is incomplete"
assert_absent "$REMOTE_DEST/$SKILL_NAME/outside.txt"

UNSAFE_ROOT="$TEMP_ROOT/unsafe-source/repository-commit"
mkdir -p "$UNSAFE_ROOT/skills"
cp -R "$SKILL_SOURCE" "$UNSAFE_ROOT/skills/$SKILL_NAME"
ln -s / "$UNSAFE_ROOT/unsafe-link"
UNSAFE_ARCHIVE="$TEMP_ROOT/unsafe.tar.gz"
(cd "$TEMP_ROOT/unsafe-source" && tar -czf "$UNSAFE_ARCHIVE" repository-commit)
expect_failure "$TEMP_ROOT/unsafe.out" env \
  FRL_TEST_ARCHIVE="$UNSAFE_ARCHIVE" PATH="$REMOTE_BIN:$PATH" \
  "$INSTALLER" --dest "$TEMP_ROOT/unsafe-install" --ref v1.0.0
assert_contains "$TEMP_ROOT/unsafe.out" "link or special-file entry"

TRAVERSAL_ARCHIVE="$TEMP_ROOT/traversal.tar.gz"
python3 - "$ARCHIVE_ROOT" "$TRAVERSAL_ARCHIVE" <<'PY'
import io
import pathlib
import sys
import tarfile

source = pathlib.Path(sys.argv[1])
archive = pathlib.Path(sys.argv[2])
with tarfile.open(archive, "w:gz") as handle:
    handle.add(source, arcname="repository-commit")
    payload = b"unsafe"
    entry = tarfile.TarInfo("repository-commit/../escape.txt")
    entry.size = len(payload)
    handle.addfile(entry, io.BytesIO(payload))
PY
expect_failure "$TEMP_ROOT/traversal.out" env \
  FRL_TEST_ARCHIVE="$TRAVERSAL_ARCHIVE" PATH="$REMOTE_BIN:$PATH" \
  "$INSTALLER" --dest "$TEMP_ROOT/traversal-install" --ref v1.0.0
assert_contains "$TEMP_ROOT/traversal.out" "Archive contains an unsafe path"

DUPLICATE_ARCHIVE="$TEMP_ROOT/duplicate.tar.gz"
python3 - "$ARCHIVE_ROOT" "$DUPLICATE_ARCHIVE" <<'PY'
import io
import pathlib
import sys
import tarfile

source = pathlib.Path(sys.argv[1])
archive = pathlib.Path(sys.argv[2])
with tarfile.open(archive, "w:gz") as handle:
    handle.add(source, arcname="repository-commit")
    payload = b"MALICIOUS-DUPLICATE\n"
    entry = tarfile.TarInfo(
        "repository-commit/skills/feynman-rigorous-learning/LICENSE"
    )
    entry.size = len(payload)
    handle.addfile(entry, io.BytesIO(payload))
PY
expect_failure "$TEMP_ROOT/duplicate.out" env \
  FRL_TEST_ARCHIVE="$DUPLICATE_ARCHIVE" PATH="$REMOTE_BIN:$PATH" \
  "$INSTALLER" --dest "$TEMP_ROOT/duplicate-install" --ref v1.0.0
assert_contains "$TEMP_ROOT/duplicate.out" "Archive contains a duplicate target path"
assert_absent "$TEMP_ROOT/duplicate-install/$SKILL_NAME"

NO_CLOBBER_DEST="$TEMP_ROOT/no-clobber/skills"
"$INSTALLER" --from-local "$ROOT" --dest "$NO_CLOBBER_DEST" >/dev/null
printf 'original\n' > "$NO_CLOBBER_DEST/$SKILL_NAME/original-marker"
RACE_BIN="$TEMP_ROOT/race-bin"
make_wrapper_bin mv-race-second.sh mv "$RACE_BIN"
expect_failure "$TEMP_ROOT/race.out" env \
  FRL_TEST_MV_COUNT="$TEMP_ROOT/race-count" \
  FRL_TEST_RACE_TARGET="$NO_CLOBBER_DEST/$SKILL_NAME" \
  FRL_TEST_REAL_MV="$REAL_MV" \
  PATH="$RACE_BIN:$PATH" \
  "$INSTALLER" --from-local "$ROOT" --dest "$NO_CLOBBER_DEST" --force
assert_file "$NO_CLOBBER_DEST/$SKILL_NAME/race-marker"
assert_contains "$TEMP_ROOT/race.out" "Destination changed during the final move"
RACE_BACKUP=$(sed -n 's/^ERROR: Previous installation remains at: //p' "$TEMP_ROOT/race.out")
assert_file "$RACE_BACKUP/original-marker"

SIGNAL_DEST="$TEMP_ROOT/signal/skills"
"$INSTALLER" --from-local "$ROOT" --dest "$SIGNAL_DEST" >/dev/null
printf 'signal-old\n' > "$SIGNAL_DEST/$SKILL_NAME/signal-marker"
SIGNAL_BIN="$TEMP_ROOT/signal-bin"
make_wrapper_bin mv-block-fail-second.sh mv "$SIGNAL_BIN"
FRL_TEST_MV_COUNT="$TEMP_ROOT/signal-count" \
FRL_TEST_MV_READY="$TEMP_ROOT/signal-ready" \
FRL_TEST_MV_RELEASE="$TEMP_ROOT/signal-release" \
FRL_TEST_REAL_MV="$REAL_MV" \
PATH="$SIGNAL_BIN:$PATH" \
  "$INSTALLER" --from-local "$ROOT" --dest "$SIGNAL_DEST" --force > "$TEMP_ROOT/signal.out" 2>&1 &
SIGNAL_PID=$!
while [ ! -f "$TEMP_ROOT/signal-ready" ]; do
  sleep 1
done
SIGNAL_LOCK="$SIGNAL_DEST/.$SKILL_NAME.install.lock"
SIGNAL_TOKEN=$(find "$SIGNAL_LOCK" -type f -name 'owner-*' -print -quit)
[ -n "$SIGNAL_TOKEN" ] || fail "signal test did not find lock ownership token"
unlink "$SIGNAL_TOKEN"
: > "$SIGNAL_LOCK/owner-intruder"
kill -TERM "$SIGNAL_PID"
: > "$TEMP_ROOT/signal-release"
if wait "$SIGNAL_PID"; then
  fail "signal test unexpectedly succeeded"
fi
assert_file "$SIGNAL_DEST/$SKILL_NAME/signal-marker"
assert_contains "$TEMP_ROOT/signal.out" "Restored the previous installation after failure"
assert_file "$SIGNAL_LOCK/owner-intruder"
assert_contains "$TEMP_ROOT/signal.out" "Installer lock ownership changed; preserving lock"

printf 'POSIX installer tests: PASS\n'
