import assert from "node:assert/strict";
import { test } from "node:test";

import { hasHeredoc } from "./detector.ts";

/** Every shell spelling of a heredoc is caught. */
test("detects every heredoc spelling", () => {
  const commands = [
    "cat <<EOF\nhello\nEOF",
    "cat <<-EOF\n\thello\nEOF",
    "python3 - <<'EOF'\nprint(1)\nEOF",
    'psql <<"SQL"\nselect 1;\nSQL',
    "cat <<\\EOF\nhello\nEOF",
    "cat << EOF\nhello\nEOF",
    "git commit -F - <<'MSG'\nsubject\nMSG",
    "cd /tmp && cat <<END\nx\nEND",
  ];

  for (const command of commands) {
    assert.equal(hasHeredoc(command), true, command);
  }
});

/** Ordinary commands, here-strings, quoted text and shifts are not heredocs. */
test("ignores everything that is not a heredoc", () => {
  const commands = [
    "cat file | wc -l",
    "printf 'a\\nb\\n' > notes.txt",
    "cat <<< 'here string'",
    'echo "a << b"',
    "echo 'a << b'",
    'git commit -m "subject"',
    "echo $((1<<2))",
    "diff <(sort a) <(sort b)",
    "[[ 1 < 2 ]]",
    "find . -name '*.rs'",
    "",
  ];

  for (const command of commands) {
    assert.equal(hasHeredoc(command), false, command);
  }
});

/** A quoted heredoc delimiter is still a heredoc when it is unquoted syntax. */
test("a quote opened before the redirect does not hide a later heredoc", () => {
  assert.equal(hasHeredoc(`echo "done" && cat <<EOF\nx\nEOF`), true);
});
