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

import { hasHeredoc } from "./detector.ts";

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
