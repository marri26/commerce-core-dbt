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

## 2026-12-08 · B1.3 · dbt ls found no sources
- **Symptom:** `dbt ls --resource-type source` → `No nodes selected`; the log showed `Found 892 macros` with no sources.
- **Cause:** `_thelook__sources.yml` hadn't been saved to disk (unsaved VS Code tab), so dbt never parsed it.
- **Fix:** saved the file at the correct path. Check `Found N sources` in the parse log, not only the final result.

## 2026-12-08 · B1.4 · sqlfluff exclude_rules ignored
- **Symptom:** pre-commit blocked the commit with ST06 even though `structure.column_order` was in `exclude_rules`.
- **Cause:** the `exclude_rules` line sat under the wrong `[section]` in `.sqlfluff`; INI keys belong to the header above them and misplaced ones are silently ignored.
- **Fix:** moved `exclude_rules` under `[sqlfluff]`. After editing `.sqlfluff`, run `sqlfluff lint` on one file before committing.
