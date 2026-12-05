# AGENTS.md

## NixOS environment

This machine is a sandboxed MicroVM guest called `box` running NixOS (`~/nix-tree/hosts/box/box.nix`) within a NixOS host called `home` (`~/nix-tree/hosts/home/home.nix`). You don't have access to any of my secrets or my ssh keys, acknowledge that when trying to use them (e.g. `git push`, etc.).

When testing the Nix configuration, prefer using `nix eval` (option values, derivations, paths) instead of `nix build`/`nixos-rebuild switch`. Build wastes time and traffic.

## Always Answer in Simple English

- Before writing your answer for me run it through the `/simple-english` skill. Make it easy to comprehend. Use concrete examples and avoid jargon / code keywords salad.

## Review Order

- `/code-review` diffs `<fixed-point>...HEAD` only, so commit the work before reviewing it: commit the phase, review against the previous commit, then amend or fix up.

## Preferred Shell Programs

- Please use `fd` instead of `find`, and `rg` instead of `grep` when using `bash` tool.

## Output Standards

- Avoid superlatives and praise. Stop telling me I am absolutely right. Give me the cold hard truth.
- For any inline comments and user facing strings ALWAYS use `/simple-english` skill
- I am running fish shell on all of my systems. If you return ANY shell commands for **me** to run, make sure they are written in fish.
