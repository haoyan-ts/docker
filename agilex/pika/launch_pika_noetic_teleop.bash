#!/bin/bash
# This script automates the Pika project setup in tmux,
# preparing each command but letting the user execute them manually.

echo "--- Pika Project Manual Start Script ---"

# --- Part 1: Start the Docker Container ---
echo "[1/3] Cleaning up old containers and starting a new one..."
if [ -n "$(docker ps -a -q)" ]; then
   docker container rm -f $(docker ps -a -q) >/dev/null 2>&1
fi

cd ~/docker/pika-noetic || { echo "Error: Directory ~/docker not found. Aborting."; exit 1; }
docker compose up -d >/dev/null 2>&1

CONTAINER_ID=$(docker compose ps -q | head -n 1)
if [ -z "$CONTAINER_ID" ]; then
    echo "Error: Could not find the running container ID. Please check 'docker ps' manually."
    exit 1
fi
echo "Container '$CONTAINER_ID' is running."

# --- Part 2: Create and Configure the tmux Session ---
SESSION_NAME="pika"
echo "[2/3] Setting up tmux session named '$SESSION_NAME'..."

tmux kill-session -t $SESSION_NAME 2>/dev/null
tmux new-session -d -s $SESSION_NAME -n "Pika-Nodes"

DOCKER_CMD="docker exec -it $CONTAINER_ID bash"

# --- Pane 0 (Core): Prepare 'roscore' ---
tmux send-keys -t $SESSION_NAME:Pika-Nodes.0 "$DOCKER_CMD" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.0 "cd ~/pika_ros" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.0 "roscore"

# --- Pane 1 (PiPER): Prepare sensor scripts ---
tmux split-window -h -t $SESSION_NAME:Pika-Nodes.0
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "$DOCKER_CMD" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "cd ~/pika_ros" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "bash src/PikaAnyArm/piper_ros/can_activate.sh && bash scripts/start_single_sensor.bash"

# --- Pane 2 (PiKA): Prepare teleop launch ---
tmux split-window -v -t $SESSION_NAME:Pika-Nodes.1
tmux send-keys -t $SESSION_NAME:Pika-Nodes.2 "$DOCKER_CMD" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.2 "source ~/miniforge3/etc/profile.d/conda.sh" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.2 "conda activate pika" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.2 "cd ~/pika_ros" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.2 "roslaunch remote_operation teleop_rand_single_piper.launch"

# Select a clean layout and position the cursor in the first pane
tmux select-layout -t $SESSION_NAME:Pika-Nodes tiled
tmux select-pane -t $SESSION_NAME:Pika-Nodes.0

# --- Part 3: Attach to the Session ---
echo "[3/3] Setup complete. Attaching to tmux session."
echo
echo ">>> ACTION REQUIRED <<<"
echo "Your workspace is ready. In each pane, simply press ENTER to run the pre-typed command."
echo
tmux attach-session -t $SESSION_NAME
