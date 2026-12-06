# Failures log

What broke, why, and the fix. One entry per incident.

## 2026-11-29 · 0.1 · git init in the wrong folder
- **Symptom:** `git status` → `fatal: not a git repository` in the project folder.
- **Cause:** `git init` had been run in the earlier folder path, before the project moved to its final location. `.git/` lives in the folder where init ran.
- **Fix:** ran `git init -b main` in the final folder. Check `pwd` before init.

## 2026-11-29 · 0.2 · `code` command not found
- **Symptom:** `zsh: command not found: code` even though VS Code was installed.
- **Cause:** VS Code's CLI isn't on PATH by default on macOS.
- **Fix:** added `/Applications/Visual Studio Code.app/Contents/Resources/app/bin` to PATH in `~/.zshrc`.

## 2026-12-06 · 0.8 · `'query_comment' is undefined` in sqlfluff
- **Symptom:** sqlfluff's dbt templater failed with `'query_comment' is undefined`, even though `dbt debug` had passed.
- **Cause:** `query-comment.comment` in `dbt_project.yml` called a macro that doesn't exist (the docs example assumes you've written it yourself). `dbt debug` doesn't render query comments, so it never noticed.
- **Fix:** removed `comment:` and kept only `job-label: true`. Use `dbt parse` or `dbt compile` to validate project config, not `dbt debug`.
