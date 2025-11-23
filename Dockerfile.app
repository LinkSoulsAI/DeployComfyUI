# Dockerfile.app
# This Dockerfile is for the final application layer.
# It uses a pre-built, specialized environment as its foundation.

# --- Base Image ---
FROM [THE_PREVIOUS_BASE_IMAGE_YOU_BUILD]

# --- Configuration ---
# Set the working directory to /workspace. This is a common convention
# for development/deployment containers, especially on platforms like Vast.ai.
WORKDIR /workspace

# --- Application Files ---
# Copy the ComfyUI application directory into the container's working directory.
COPY ComfyUI ComfyUI

# Copy the start script and make it executable.
# This script ('start.sh') likely contains the specific commands (e.g., Conda activation,
# setting environment variables, and running ComfyUI's main server process)
# required to launch the application correctly.
COPY start.sh .
RUN chmod +x /workspace/start.sh

# --- Networking ---
# Expose the necessary ports for the application.
# Port 22: Typically used for SSH access (common on GPU cloud platforms like Vast.ai).
EXPOSE 22
# Port 8188: The default port for the ComfyUI web interface.
EXPOSE 8188

# --- Execution Command ---
# Define the default command to run when the container starts.
# NOTE: As the comment indicates, platforms like vast.ai often ignore the CMD
# and require users to manually specify the startup script/command when
# creating the instance.
CMD ["/bin/bash", "/workspace/start.sh"]