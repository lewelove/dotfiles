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
export function hasHeredoc(command: string): boolean {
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
