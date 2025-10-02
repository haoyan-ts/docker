# Use ROS Humble desktop full as base image
FROM osrf/ros:humble-desktop-full

# Set working directory
WORKDIR /app

# Update package lists and install essential packages
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    git \
    vim \
    nano \
    udev \
    zip \
    build-essential \
    python3-pip \
    python3-colcon-common-extensions \
    python3-rosdep \
    python3-vcstool \
    && rm -rf /var/lib/apt/lists/*

# Copy source code
# COPY . .


# Create ros user for security
RUN useradd -m -s /bin/bash ros && \
    echo 'ros:ros' | chpasswd && \
    adduser ros sudo

# Change ownership of the app directory to the ros user
RUN chown -R ros:ros /app
USER ros

# Source ROS setup in bashrc
RUN echo "source /opt/ros/humble/setup.bash" >> /home/ros/.bashrc

# Start bash shell by default
CMD ["/bin/bash"]