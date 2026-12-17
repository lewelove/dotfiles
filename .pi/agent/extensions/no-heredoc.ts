/**
 * Blocks heredocs in the bash tool.
 *
 * File content belongs in edit or write and file reads belong in read, so a
 * heredoc is always the wrong tool here: it hides a whole file inside one
 * command string and the refusal costs a retry. The reason names the
 * replacement, so the next call is right.
 */

import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { isToolCallEventType } from "@earendil-works/pi-coding-agent";

const REASON =
  "No heredoc: write file content with `edit` or `write` tools, and read files with `read`. " +
  "For a commit message, write the `/tmp/git-commit-msg.txt` file and pass it to `git commit -F <path>`.";

export default function (pi: ExtensionAPI) {
  pi.on("tool_call", (event) => {
    if (!isToolCallEventType("bash", event)) {
      return;
    }

    if (!hasHeredoc(event.input.command)) {
      return;
    }

    return { block: true, reason: REASON };
  });
}

/**
 * Detects a heredoc in one shell command.
 *
 * A heredoc is `<<WORD`, optionally `<<-WORD`, optionally quoted or
 * backslash-escaped. `<<<` is a here-string, single line, and allowed.
 *
 * Two things are not heredocs and are skipped:
 * - `<<` inside a quoted string, where it is literal text;
 * - a shift in arithmetic expansion, `$((1<<2))`. Heredoc delimiters start
 *   with a letter or an underscore, so requiring that costs no real delimiter.
 */
function hasHeredoc(command: string): boolean {
  let quote: '"' | "'" | null = null;

  for (let i = 0; i < command.length; i += 1) {
    const char = command[i];

    if (quote === "'") {
      if (char === "'") quote = null;
      continue;
    }

    if (quote === '"') {
      if (char === "\\") {
        i += 1;
      } else if (char === '"') {
        quote = null;
      }
      continue;
    }

    if (char === "\\") {
      i += 1;
      continue;
    }

    if (char === "'" || char === '"') {
      quote = char;
      continue;
    }

    if (char === "<" && command[i + 1] === "<") {
      if (startsHeredoc(command, i + 2)) return true;
      i += 1;
    }
  }

  return false;
}

/** Whether the characters after `<<` open a heredoc rather than `<<<` or `<<(`. */
function startsHeredoc(command: string, from: number): boolean {
  let i = from;

  if (command[i] === "<" || command[i] === "(") return false;
  if (command[i] === "-") i += 1;

  while (command[i] === " " || command[i] === "\t") i += 1;

  if (command[i] === "\\") i += 1;
  if (command[i] === "'" || command[i] === '"') i += 1;

  return /[A-Za-z_]/.test(command[i] ?? "");
}
