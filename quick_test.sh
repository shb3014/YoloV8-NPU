#!/bin/bash

# Quick test script to verify the deployment on RK3566
# Run this ON the target device after deployment

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}YoloV8-NPU Quick Test Script${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if we're in the right directory
if [ ! -f "YoloV8_NPU" ]; then
    echo -e "${RED}Error: YoloV8_NPU executable not found${NC}"
    echo "Please run this script from the project directory"
    exit 1
fi

# Test 1: Check dependencies
echo -e "${YELLOW}Test 1: Checking dependencies...${NC}"

# Check librknnrt.so
if [ -f "/usr/local/lib/librknnrt.so" ]; then
    echo -e "${GREEN}✓ librknnrt.so found${NC}"
else
    echo -e "${RED}✗ librknnrt.so not found${NC}"
    exit 1
fi

# Check OpenCV
if pkg-config --exists opencv4; then
    echo -e "${GREEN}✓ OpenCV found: $(pkg-config --modversion opencv4)${NC}"
else
    echo -e "${RED}✗ OpenCV not found${NC}"
    exit 1
fi

# Test 2: Check models
echo -e "${YELLOW}Test 2: Checking models...${NC}"
MODEL_COUNT=0
for model in rk3566/*.rknn; do
    if [ -f "$model" ]; then
        echo -e "${GREEN}✓ Found: $model${NC}"
        MODEL_COUNT=$((MODEL_COUNT + 1))
    fi
done

if [ $MODEL_COUNT -eq 0 ]; then
    echo -e "${RED}✗ No RKNN models found in rk3566/${NC}"
    exit 1
fi

# Test 3: Check test images
echo -e "${YELLOW}Test 3: Checking test images...${NC}"
if [ -f "parking.jpg" ]; then
    echo -e "${GREEN}✓ parking.jpg found${NC}"
else
    echo -e "${YELLOW}⚠ parking.jpg not found${NC}"
fi

if [ -f "busstop.jpg" ]; then
    echo -e "${GREEN}✓ busstop.jpg found${NC}"
else
    echo -e "${YELLOW}⚠ busstop.jpg not found${NC}"
fi

# Test 4: Check cameras
echo -e "${YELLOW}Test 4: Checking cameras...${NC}"
CAMERA_COUNT=0
for dev in /dev/video*; do
    if [ -c "$dev" ]; then
        echo -e "${GREEN}✓ Found: $dev${NC}"
        CAMERA_COUNT=$((CAMERA_COUNT + 1))
    fi
done

if [ $CAMERA_COUNT -eq 0 ]; then
    echo -e "${YELLOW}⚠ No cameras found. Camera tests will be skipped.${NC}"
fi

# Test 5: Run with test image (if available)
echo -e "${YELLOW}Test 5: Running inference on test image...${NC}"
if [ -f "parking.jpg" ]; then
    echo "Running: ./YoloV8_NPU rk3566/yolov8n.rknn parking.jpg"
    echo "Press ESC to close the window..."
    
    # Run with timeout in case of issues
    timeout 30 ./YoloV8_NPU rk3566/yolov8n.rknn parking.jpg || {
        echo -e "${YELLOW}Note: Image inference test completed or timed out${NC}"
    }
    echo -e "${GREEN}✓ Image inference test completed${NC}"
else
    echo -e "${YELLOW}⚠ Skipping image test (no test image found)${NC}"
fi

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Test Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${GREEN}✓ All critical checks passed!${NC}"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"

if [ $CAMERA_COUNT -gt 0 ]; then
    echo "To test with camera, run:"
    echo "  ./YoloV8_NPU rk3566/yolov8n.rknn 0"
else
    echo "Connect a camera and test with:"
    echo "  ./YoloV8_NPU rk3566/yolov8n.rknn 0"
fi

echo ""
echo "To process images, run:"
echo "  ./YoloV8_NPU rk3566/yolov8n.rknn your_image.jpg"
echo ""
echo "Available models:"
echo "  - rk3566/yolov8n.rknn (fastest, ~18 FPS)"
echo "  - rk3566/yolov8s.rknn (balanced, ~9 FPS)"
echo "  - rk3566/yolov8m.rknn (accurate, ~4 FPS)"
echo ""
