#!/bin/sh
set -eu

task_file=${TASKCRAFT_TASK_FILE:?TaskCraft did not provide TASKCRAFT_TASK_FILE}
result_file=${TASKCRAFT_RESULT_FILE:?TaskCraft did not provide TASKCRAFT_RESULT_FILE}
: "${OPENCODE_MODEL:?Set OPENCODE_MODEL to provider/model}"

if [ ! -r "$task_file" ]; then
  echo "TaskCraft task file is not readable" >&2
  exit 66
fi

# Save TaskCraft's temporary files before removing every TaskCraft variable from the child environment.
prompt_file="$OPENCODE_RUNTIME_DIR/task.md"
opencode_output="$OPENCODE_RUNTIME_DIR/result.md"
install -o opencode -g opencode -m 0600 "$task_file" "$prompt_file"
for variable in $(env | sed -n 's/^\(TASKCRAFT_[A-Za-z0-9_]*\)=.*/\1/p'); do
  unset "$variable"
done

# The TaskCraft checkout is an ephemeral temp directory. Give only that checkout to OpenCode's UID.
checkout=$(pwd -P)
case "$checkout" in
  /tmp/*) ;;
  *) echo "TaskCraft checkout is outside the expected ephemeral /tmp directory" >&2; exit 70 ;;
esac
chown -R opencode:opencode -- "$checkout"

set +e
setpriv --reuid=opencode --regid=opencode --init-groups \
  opencode run --standalone --auto --model "$OPENCODE_MODEL" \
  --file "$prompt_file" \
  "Complete the TaskCraft issue described in the attached Markdown. Follow the agent instructions included there and work only in the current repository checkout. Return a concise summary for TaskCraft, including changes and any verification performed." \
  > "$opencode_output"
opencode_status=$?
set -e

if [ "$opencode_status" -ne 0 ]; then
  echo "OpenCode failed with exit code $opencode_status" >&2
  exit "$opencode_status"
fi

if [ ! -s "$opencode_output" ]; then
  echo "OpenCode completed without a summary" >&2
  exit 65
fi

# Keep the TaskCraft result concise even if the model ignores the requested summary length.
head -c 12000 "$opencode_output" > "$result_file"
if [ "$(wc -c < "$opencode_output")" -gt 12000 ]; then
  printf '\n\n[Summary truncated to 12000 bytes.]\n' >> "$result_file"
fi
head -c 1000 "$result_file"
