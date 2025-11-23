#!/bin/bash
# Description: ComfyUI startup script, includes checks and launch logic.
# NOTE: Model file and directory checking/downloading logic mentioned in the
# original description is not present in the script content, but the main
# execution logic is fully translated.

# set -e: Exit immediately if any command fails.
# set -x: Print commands and their arguments as they are executed (for debugging).
set -ex


# --- Environment Variable Setup ---
export TOKENIZERS_PARALLELISM=false
echo "Setting TOKENIZERS_PARALLELISM... Now, value is:"
echo $TOKENIZERS_PARALLELISM


# --- Process and Path Definitions ---
# Fix: Use Python from the cp312t28 Conda environment
COMMAND="/opt/conda/envs/cp312t28/bin/python /workspace/ComfyUI/main.py --listen 0.0.0.0 --use-sage-attention"
LOG_FILE="/workspace/log.comfyui.log"
# Fix: Ensure pgrep matches the correct Python process
PROCESS_NAME="/opt/conda/envs/cp312t28/bin/python /workspace/ComfyUI/main.py"


# --- Check if the process is already running ---
if pgrep -f "$PROCESS_NAME" > /dev/null; then
    echo "ERROR: Detected '$PROCESS_NAME' process is already running."
    exit 1
fi

# --- Start the New Process ---
# nohup: Stands for "no hang up," ensures the process continues running after the user exits the terminal.
# Note: /bin/bash might print libtinfo warnings here, which are harmless.
nohup $COMMAND > $LOG_FILE 2>&1 &


# --- Verify Startup Result ---
PROC_ID=$!
sleep 2

if pgrep -f "$PROCESS_NAME" > /dev/null; then
    echo "Successfully launched '$PROCESS_NAME'!"
    echo "Process PID: $PROC_ID"
    echo "Log output has been redirected to: $LOG_FILE"
    echo "You can view the logs in real-time using 'docker exec -it <container_ID> tail -f $LOG_FILE'."
else
    echo "ERROR: Failed to start '$PROCESS_NAME'!"
    echo "Please check the '$LOG_FILE' file for error information."
    exit 1
fi


# Key to keeping the container running:
# Monitor the ComfyUI process; if it exits, the script terminates, stopping the container.
echo "Startup script finished. Container will stay running to support the background process."
wait $PROC_ID

echo "ComfyUI process has stopped. Container exiting."
exit 0