#!/bin/bash

# Deployment script for YoloV8-NPU to RK3566
# Target Device: 192.168.1.45
# Username: ubuntu
# Password: shb084ww

set -e

# Configuration
TARGET_IP="192.168.1.45"
TARGET_USER="ubuntu"
TARGET_DIR="/home/ubuntu/YoloV8-NPU"
TARGET_PASSWORD="shb084ww"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}YoloV8-NPU Deployment Script${NC}"
echo -e "${GREEN}Target: ${TARGET_USER}@${TARGET_IP}${NC}"
echo -e "${GREEN}========================================${NC}"

# Function to run SSH commands with password
run_ssh() {
    sshpass -p "${TARGET_PASSWORD}" ssh -o StrictHostKeyChecking=no "${TARGET_USER}@${TARGET_IP}" "$@"
}

# Function to copy files with password
run_scp() {
    sshpass -p "${TARGET_PASSWORD}" scp -o StrictHostKeyChecking=no -r "$@"
}

# Check if sshpass is installed
if ! command -v sshpass &> /dev/null; then
    echo -e "${YELLOW}sshpass is not installed. Installing...${NC}"
    sudo apt-get update
    sudo apt-get install -y sshpass
fi

# Test connection
echo -e "${YELLOW}Testing connection to target device...${NC}"
if run_ssh "echo 'Connection successful'"; then
    echo -e "${GREEN}✓ Connection successful${NC}"
else
    echo -e "${RED}✗ Connection failed. Please check IP, username, and password.${NC}"
    exit 1
fi

# Create target directory
echo -e "${YELLOW}Creating target directory...${NC}"
run_ssh "mkdir -p ${TARGET_DIR}"

# Copy project files
echo -e "${YELLOW}Copying project files to target device...${NC}"
run_scp ./src ./include ./rk3566 ./CMakeLists.txt ./parking.jpg ./busstop.jpg "${TARGET_USER}@${TARGET_IP}:${TARGET_DIR}/"

echo -e "${GREEN}✓ Files copied successfully${NC}"

# Install dependencies on target
echo -e "${YELLOW}Checking and installing dependencies on target device...${NC}"
run_ssh "bash -s" << 'ENDSSH'
    set -e
    
    echo "Updating package lists..."
    sudo apt-get update
    
    echo "Installing build essentials..."
    sudo apt-get install -y cmake build-essential git wget curl
    
    # Check if OpenCV is installed
    if ! pkg-config --exists opencv4; then
        echo "OpenCV not found. Please install OpenCV manually."
        echo "Follow: https://qengineering.eu/install-opencv-on-raspberry-64-os.html"
    else
        echo "✓ OpenCV is installed"
        pkg-config --modversion opencv4
    fi
    
    # Check if RKNPU2 runtime is installed
    if [ ! -f "/usr/local/lib/librknnrt.so" ]; then
        echo "Installing RKNPU2 runtime..."
        cd /tmp
        
        # Download RKNPU2 toolkit
        if [ ! -d "rknn-toolkit2" ]; then
            git clone https://github.com/airockchip/rknn-toolkit2.git
        fi
        
        cd rknn-toolkit2/rknpu2/runtime/Linux/librknn_api
        
        # Copy runtime library
        sudo cp aarch64/librknnrt.so /usr/local/lib/
        sudo ldconfig
        
        # Copy headers
        sudo cp include/rknn_*.h /usr/local/include/
        
        echo "✓ RKNPU2 runtime installed"
        
        # Cleanup
        cd /tmp
        rm -rf rknn-toolkit2
    else
        echo "✓ RKNPU2 runtime is already installed"
    fi
ENDSSH

echo -e "${GREEN}✓ Dependencies checked/installed${NC}"

# Build the project on target
echo -e "${YELLOW}Building project on target device...${NC}"
run_ssh "bash -s" << ENDSSH
    set -e
    cd ${TARGET_DIR}
    
    # Clean previous build
    rm -rf build
    mkdir -p build
    cd build
    
    echo "Running CMake..."
    cmake ..
    
    echo "Building with make..."
    make -j\$(nproc)
    
    echo "Build completed successfully!"
ENDSSH

echo -e "${GREEN}✓ Build completed successfully${NC}"

# Test the application
echo -e "${YELLOW}Testing application with static image...${NC}"
run_ssh "cd ${TARGET_DIR} && ./YoloV8_NPU rk3566/yolov8n.rknn parking.jpg" || echo -e "${YELLOW}Note: GUI test may fail over SSH. Try running on the device directly.${NC}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo "1. SSH into the device: ssh ${TARGET_USER}@${TARGET_IP}"
echo "2. Navigate to: cd ${TARGET_DIR}"
echo "3. Run with camera: ./YoloV8_NPU rk3566/yolov8n.rknn 0"
echo "4. Run with image: ./YoloV8_NPU rk3566/yolov8n.rknn parking.jpg"
echo ""
echo -e "${YELLOW}Available models:${NC}"
echo "  - rk3566/yolov8n.rknn (fastest, ~18 FPS)"
echo "  - rk3566/yolov8s.rknn (balanced, ~9 FPS)"
echo "  - rk3566/yolov8m.rknn (accurate, ~4 FPS)"
echo ""
