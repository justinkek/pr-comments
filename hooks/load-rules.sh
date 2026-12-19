#!/usr/bin/env bash

payload="$(cat)"

. "$(dirname "$0")/lib/old-name-lib.sh"
. "$(dirname "$0")/lib/settings.sh"
. "$(dirname "$0")/lib/say.sh"

rules="$(plugin_folder rules)/pr-watcher.md"
[ -f "$rules" ] || exit 0

rules_filtered "$rules" | sed "s|{scripts}|$(plugin_folder scripts)|g" | hook_say "$(hook_event_of "$payload")"
