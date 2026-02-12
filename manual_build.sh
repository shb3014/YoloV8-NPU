#!/bin/bash

# Manual build script for RK3566
# Run this ON the target device

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}YoloV8-NPU Build Script for RK3566${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if we're in the project directory
if [ ! -f "CMakeLists.txt" ]; then
    echo -e "${RED}Error: CMakeLists.txt not found${NC}"
    echo "Please run this script from the project root directory"
    exit 1
fi

# Install dependencies
echo -e "${YELLOW}Checking dependencies...${NC}"

# Check for cmake
if ! command -v cmake &> /dev/null; then
    echo "Installing CMake..."
    sudo apt-get update
    sudo apt-get install -y cmake
fi

# Check for make
if ! command -v make &> /dev/null; then
    echo "Installing build-essential..."
    sudo apt-get install -y build-essential
fi

# Check for OpenCV
if ! pkg-config --exists opencv4; then
    echo -e "${RED}Error: OpenCV not found${NC}"
    echo "Please install OpenCV first:"
    echo "  sudo apt-get install libopencv-dev"
    echo "Or follow: https://qengineering.eu/install-opencv-on-raspberry-64-os.html"
    exit 1
else
    echo -e "${GREEN}✓ OpenCV found: $(pkg-config --modversion opencv4)${NC}"
fi

# Check for RKNPU2 library
if [ ! -f "/usr/local/lib/librknnrt.so" ]; then
    echo -e "${RED}Error: librknnrt.so not found${NC}"
    echo "Installing RKNPU2 runtime..."
    
    # Save current directory
    ORIG_DIR=$(pwd)
    
    cd /tmp
    
    # Download RKNPU2 toolkit if not exists
    if [ ! -d "rknn-toolkit2" ]; then
        git clone https://github.com/airockchip/rknn-toolkit2.git
    fi
    
    cd rknn-toolkit2/rknpu2/runtime/Linux/librknn_api
    
    # Copy runtime library
    sudo cp aarch64/librknnrt.so /usr/local/lib/
    sudo ldconfig
    
    # Copy headers
    sudo cp include/rknn_*.h /usr/local/include/
    
    echo -e "${GREEN}✓ RKNPU2 runtime installed${NC}"
    
    # Return to original directory
    cd "$ORIG_DIR"
    
    # Cleanup
    rm -rf /tmp/rknn-toolkit2
else
    echo -e "${GREEN}✓ RKNPU2 runtime found${NC}"
fi

# Clean previous build
echo -e "${YELLOW}Cleaning previous build...${NC}"
rm -rf build
mkdir -p build

# Build
echo -e "${YELLOW}Running CMake...${NC}"
cd build
cmake ..

echo -e "${YELLOW}Building with make...${NC}"
make -j$(nproc)

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Build Complete!${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if executable exists
cd ..
if [ -f "YoloV8_NPU" ]; then
    echo -e "${GREEN}✓ Executable created: YoloV8_NPU${NC}"
    echo ""
    echo -e "${YELLOW}Test the application:${NC}"
    echo "  ./YoloV8_NPU rk3566/yolov8n.rknn parking.jpg"
    echo "  ./YoloV8_NPU rk3566/yolov8n.rknn 0  (for camera)"
    echo ""
else
    echo -e "${RED}✗ Build failed: executable not found${NC}"
    exit 1
fi
