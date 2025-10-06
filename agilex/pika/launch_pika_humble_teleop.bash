#!/bin/bash
# This script automates the Pika project setup in tmux,
# preparing each command but letting the user execute them manually.

echo "--- Pika Teleop Start Script ---"

# --- Part 1: Start the Docker Container ---
echo "[1/3] Cleaning up old containers and starting a new one..."
if [ -n "$(docker ps -a -q)" ]; then
   docker container rm -f $(docker ps -a -q) >/dev/null 2>&1
fi

cd ~/repo/ts-docker-env/agilex/pika/pika-humble || { echo "Error: Directory ~/docker not found. Aborting."; exit 1; }
docker compose up ros-humble-pika-teleop -d >/dev/null 2>&1

CONTAINER_ID=$(docker compose ps -q | head -n 1)
if [ -z "$CONTAINER_ID" ]; then
    echo "Error: Could not find the running container ID. Please check 'docker ps' manually."
    exit 1
fi
echo "Container '$CONTAINER_ID' is running."

# --- Part 2: Create and Configure the tmux Session ---
SESSION_NAME="pika-humble-teleop"
echo "[2/3] Setting up tmux session named '$SESSION_NAME'..."

tmux kill-session -t $SESSION_NAME 2>/dev/null
tmux new-session -d -s $SESSION_NAME -n "Pika-Nodes"

DOCKER_CMD="docker exec -it $CONTAINER_ID bash"

# --- Pane 0 (Pika): Prepare roscore and sensor scripts ---
tmux send-keys -t $SESSION_NAME:Pika-Nodes.0 "$DOCKER_CMD" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.0 "cd ~/pika_ros" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.0 "bash src/PikaAnyArm/piper/piper_ros/can_activate.sh && bash scripts/start_single_sensor.bash"

# --- Pane 1 (Teleop): Prepare teleop launch ---
tmux split-window -h -t $SESSION_NAME:Pika-Nodes.0
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "$DOCKER_CMD" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "source ~/miniforge3/bin/activate" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "conda activate pika" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "export PYTHONPATH=$PYTHONPATH:/home/ros/miniforge3/envs/pika/lib/python3.10/site-packages" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "cd ~/pika_ros" C-m
tmux send-keys -t $SESSION_NAME:Pika-Nodes.1 "ros2 launch pika_remote_piper teleop_rand_single_piper.launch.py"

# Select a clean layout and position the cursor in the first pane
tmux select-layout -t $SESSION_NAME:Pika-Nodes even-horizontal
tmux select-pane -t $SESSION_NAME:Pika-Nodes.0

# --- Part 3: Attach to the Session ---
echo "[3/3] Setup complete. Attaching to tmux session."
echo
echo ">>> ACTION REQUIRED <<<"
echo "Your workspace is ready. In each pane, simply press ENTER to run the pre-typed command."
echo
tmux attach-session -t $SESSION_NAME
