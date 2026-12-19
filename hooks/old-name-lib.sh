#!/usr/bin/env bash

# The plugin was called pr-comments until 0.6.0. Sourced before the settings
# libraries, so what it sets is what they read.
#
# A person who set a setting in their environment under that name keeps it:
# each PR_COMMENTS_ variable stands in for the PR_WATCHER_ one where that one
# is not set.
for old_name in HOME ANSWER_THREADS; do
  old="PR_COMMENTS_$old_name"
  new="PR_WATCHER_$old_name"
  if [ -z "${!new-}" ] && [ -n "${!old-}" ]; then
    export "$new=${!old}"
  fi
done

# The old folder held the settings file. Where the new folder has none and the
# old one has, the file is copied across, and the old folder is left as it was.
old_home="${PR_COMMENTS_HOME:-$HOME/.pr-comments}"
new_home="${PR_WATCHER_HOME:-$HOME/.pr-watcher}"
if [ ! -f "$new_home/settings.json" ] && [ -f "$old_home/settings.json" ] \
  && [ "$old_home" != "$new_home" ]; then
  mkdir -p "$new_home" 2>/dev/null && cp "$old_home/settings.json" "$new_home/settings.json" 2>/dev/null
fi
unset old_name old new old_home new_home
