# Deploy ComfyUI
This repository provides a robust, two-stage Docker setup for deploying ComfyUI with high-performance custom nodes like SageAttention and Nunchaku. It uses a multi-stage build to compile complex Python/CUDA dependencies in a large builder image and then transfers the optimized environment to a minimal runtime image. This process ensures fast deployment and a small final image size, offering a production-ready environment for GPU cloud platforms.

# Step by step

### Install Docker on Ubuntu

##### Stop and purge docker if you need
``` bash
sudo systemctl stop docker
sudo rm -f /etc/apt/sources.list.d/*docker*.list
sudo apt purge docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin docker-ce-rootless-extras -y
sudo rm -rf /var/lib/docker
sudo rm -rf /var/lib/containerd
rm -rf ~/.docker
sudo rm -rf /etc/docker
sudo apt update
```

##### Update CA and essential tools
``` bash
sudo apt-get update
sudo apt-get install \
    ca-certificates \
    curl \
    gnupg \
    lsb-release
```

##### Update key from Docker.com 
``` bash
sudo mkdir -m 0755 -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
```

##### Update apt repository of Docker.com
``` bash
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
```

##### Install Docker
``` bash
sudo apt-get update
sudo apt-get install docker-ce docker-ce-cli containerd.io docker-compose-plugin
```

##### [Optional] Add current user to 'docker group'
``` bash
sudo usermod -aG docker $USER
```
Then, you should re-login in to make this take effect.

##### [Optional] Define where to store docker image
``` bash
sudo vim /etc/docker/daemon.json
cat /etc/docker/daemon.json 
{
    "data-root":"/data/disk/docker/images"
}

sudo systemctl stop docker
sudo systemctl daemon-reload
sudo systemctl restart docker

docker info | grep "Docker Root Dir"
 Docker Root Dir: /data/disk/docker/images
```

##### Login to docker.com
``` bash
docker login -u [YOUR_DOCKER.COM_USERNAME]
```

### Build the two dockerfile
The core idea here is to use a multi-stage build:

Dockerfile.base: Builds the stable, large environment (Python, CUDA dependencies, custom node compilation). This is done once and rarely changes.

Dockerfile.app: Uses the environment from the base image to install ComfyUI and handle application-specific logic (models, startup scripts). This layer is lightweight and quick to rebuild for testing stability.

##### Frist, the Dockerfile.base
This step compiles the fundamental Python and CUDA dependencies, including custom nodes like SageAttention, in a large builder image. This process is time-consuming but stable.
``` bash
docker build -t [YOUR_DOCKER.COM_USERNAME]/[BASE_IMAGE_NAME]:[BASE_TAG] -f Dockerfile.base .
```

##### Second, the Dockerfile.app
This step copies the optimized environment from the base image, installs ComfyUI, and adds any necessary startup scripts or model download logic. This final image is minimal and production-ready.
``` bash
docker build -t [YOUR_DOCKER.COM_USERNAME]/[APP_IMAGE_NAME]:[APP_TAG] -f Dockerfile.app .
```

##### Try to run it to see if comfyui is there
Run the final application image to ensure ComfyUI is installed correctly, the custom nodes are present, and the startup script works.
``` bash
docker run -it --rm --entrypoint /bin/bash [YOUR_DOCKER.COM_USERNAME]/[APP_IMAGE_NAME]:[APP_TAG]
cd /workspace
./start.sh
```

### Push to docker.com
##### check your images again
``` bash
docker images
```

##### Re-tag your images if it is not correct
``` bash
docker tag [CURRENT_TAG_of_Dockerfile.app] [YOUR_DOCKER.COM_USERNAME]/[APP_IMAGE_NAME]:[APP_TAG]
docker images
```

##### Push to docker.com
``` bash
docker push [YOUR_DOCKER.COM_USERNAME]/[APP_IMAGE_NAME]:[APP_TAG]
```

### Run on vast.ai (runpod is similar)
After successfully pushing your final application image ([YOUR_DOCKER.COM_USERNAME]/[APP_IMAGE_NAME]:[APP_TAG]) to Docker Hub, follow these steps to deploy and run it on Vast.ai:

1. Rent an Instance
Search for an Instance: On the Vast.ai Search page, filter for a machine with the required GPU Type, Quantity, and VRAM for ComfyUI. Ensure the Disk Space is large enough to download all your Stable Diffusion models, VAEs, and checkpoints.

Select Template: When configuring the instance, choose the "Custom" template.

2. Configure the Docker Image
Image Path: In the configuration panel, under "Image" or "Image Path:Tag", enter the full tag of your application image:

[YOUR_DOCKER.COM_USERNAME]/[APP_IMAGE_NAME]:[APP_TAG]

3. Docker Repository Authentication (If Private)
Access Credentials: If your Docker image is set to private on Docker Hub, you must provide authentication.

Locate the "Docker Repository Authentication" section.

Enter your Docker.com Username and a Personal Access Token or Password. (If using Docker Hub, the Server Name can typically be left empty or set to docker.io).

4. Port Mapping and Start Command
Since cloud GPU platforms like Vast.ai usually expose container ports to the host machine via a proxy, you need to ensure the ComfyUI service is both started correctly and publicly accessible within the container.

Ports: ComfyUI typically runs on port 8188. You must map this port.

Find the "Ports" setting (sometimes labeled "Container Ports").

Add a mapping, for example: 8188:8188. The External Port will be the one you access via the Vast.ai interface (usually linked to the OPEN button).

On-start Script: Vast.ai may override your container's ENTRYPOINT/CMD. You need to manually instruct the system to run your startup script and ensure it listens publicly (0.0.0.0).

In the "On-start Script" box, enter the command to launch your application.
/workspace/start.sh

5. Launch and Access
Launch: Click "RENT" to start the instance.

Access: Once the instance is running (status is green/active), go to the Instances tab. Click the "CONNECT" or "OPEN" button next to the mapped port (e.g., 8188). This will open the ComfyUI web interface in your browser.