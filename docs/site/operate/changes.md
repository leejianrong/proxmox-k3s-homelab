# Make a change

`main` is protected in this repo and in the guestbook repo, because Argo CD applies
whatever is on it. Changes go in through a pull request whose checks have passed.

```bash
git switch -c my-change
# edit files
make check
git commit -am "Say what changed"
git push -u origin my-change
gh pr create --fill
gh pr checks --watch
gh pr merge --squash
git switch main && git pull
```

A new file needs `git add` before the commit.

## Scans

The `check` job also runs `zizmor` on the CI workflows and `trivy` on every
manifest and rendered chart. A high or critical finding blocks the merge. Run the
manifest scan yourself with `make scan` (needs `trivy` and `helm`).

To accept a finding, add it to `.trivyignore.yaml` with the file it applies to and
the reason.

## What GitHub enforces

| Rule | This repo | Guestbook |
|---|---|---|
| Pull request, squash merge only | yes | yes |
| Checks that must pass | `check`, `build` | `test`, `secret-scan`, `scan` |
| CodeQL must report nothing serious | | yes |
| No force push or deletion of `main` | yes | yes |
| Release tags `v*` cannot be moved or deleted | | yes |
| CI actions pinned to a commit, from an allowed list | yes | yes |

No approval is required, as there is one person and GitHub does not let you
approve your own pull request. The repo owner can still remove these rules, so
they do not protect against someone who takes over the GitHub account. Use 2FA.
