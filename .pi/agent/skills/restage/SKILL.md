---
name: restage
description: Rewrite unpushed local commits into clean domain commits. Use when a branch has review-fix or mixed-domain commits before a push, or when the user says restage, squash unpushed, regroup commits, or clean history without pushing.
disable-model-invocation: true
---

# Restage

Rewrite the unpushed commits on the current branch into a small set of clean
domain commits. Keep the final working tree exactly as it is. Throw away the
old commit boundaries and messages. Never push. Never rewrite pushed history.
Commit messages follow the `commit-rules` skill.

## Stop before you change anything

Do not continue if any of these is true. Ask the user instead.

- The working tree is dirty. Uncommitted work is not part of the rewrite.
- There is no upstream branch and the user gave no fixed point.
- The range contains a merge commit.
- The commits are already pushed. Rewriting them would break other clones.

## 1. Find the range

The default fixed point is the upstream branch.

```bash
git rev-parse --abbrev-ref '@{u}'
git log --oneline '@{u}..HEAD'
git diff --stat '@{u}..HEAD'
```

If the user names a commit, branch, or tag, use that instead. Show the list and
the diff stat to the user.

Create a backup ref before the reset:

```bash
git branch "restage-backup-$(date +%Y%m%d-%H%M%S)"
```

## 2. Group the work

Read the commit bodies, not only the subjects.

Use the grouping the user already gave in this conversation if there is one.
Otherwise split by natural seams: a crate, a feature slice, a tooling area, a
documentation area. Do not group by file type alone.

For each group, decide:

- The paths it owns.
- A subject that passes `commit-rules`: imperative, lowercase, 50 characters.
  If the subject does not fit in 50 characters, the group is too big. Split it.

Put pure file moves, module splits, and deletions in the last group. They are
easy to review on their own.

Print the plan in your reply, then continue. Do not wait for approval. The
backup ref and the tree check make the rewrite reversible.

## 3. Reset with mixed, never hard

```bash
git reset --mixed <fixed-point>
```

The working tree stays. The index goes back to the fixed point. `git status`
should now show the whole final change as unstaged work.

## 4. Rebuild the groups

The working tree holds the final state. Stage one group's paths at a time:

```bash
git add -A <paths>
git commit
```

`git add -A <paths>` is required. It also stages deletions.

If one file spans two groups, use `git add -p` or `git apply --cached` for the
hunks. Keep this rare. A file with two unrelated changes is a sign that the
domain boundary is wrong.

After every commit, run `git status` and confirm that only the intended paths
are staged. A staged deletion from an earlier `git rm` can leak into the next
commit.

Read `commit-rules` before writing any message. Do not reuse the old messages
if they describe the old commit boundaries. Describe the domain state that the
commit now holds.

## 5. Verify, then drop the backup

The most important check:

```bash
git diff <backup-ref> HEAD
```

This must be empty. An empty diff means the two trees are byte-identical.

Then check:

```bash
git log --oneline <fixed-point>..HEAD
git status
```

Run the project gates. If the project has a fast gate, run that first. Then run
the full gate the project documents.

Only when the tree check is empty and the gates pass, drop the backup:

```bash
git branch -D <backup-ref>
```

The old commits stay in the reflog for about 90 days. If you want a review of
the new history, drop the backup after that review, not before.

## 6. Recovery

To return to the original state:

```bash
git reset --mixed <backup-ref>
git checkout <backup-ref> -- .
```

Then inspect `git status` before doing anything else.

## Rules

- Never commit ignored files such as local specs, build output, or secrets.
- Do not claim a group is buildable if you did not check it. Say so.
- If the rewrite grows the diff, stop. A restage must not add new code.
