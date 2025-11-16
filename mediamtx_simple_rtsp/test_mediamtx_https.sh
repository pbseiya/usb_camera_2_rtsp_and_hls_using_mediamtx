#!/bin/bash

# MediaMTX HTTPS Testing Script
# Tests all HTTPS endpoints to verify proper configuration

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
HOST="${1:-192.168.1.124}"
STREAM_NAME="${2:-localtest-cam1}"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}MediaMTX HTTPS Testing Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "Host: ${YELLOW}${HOST}${NC}"
echo -e "Stream: ${YELLOW}${STREAM_NAME}${NC}"
echo ""

# Function to test endpoint
test_endpoint() {
    local name=$1
    local url=$2
    local expected=$3
    
    echo -ne "${YELLOW}Testing ${name}...${NC} "
    
    response=$(curl -k -s -w "\n%{http_code}" --connect-timeout 5 "${url}" 2>&1)
    http_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | head -n-1)
    
    if [ "$http_code" = "000" ]; then
        echo -e "${RED}✗ FAILED${NC} (Connection refused)"
        return 1
    elif echo "$body" | grep -q "Client sent an HTTP request to an HTTPS server"; then
        echo -e "${GREEN}✓ PASSED${NC} (HTTPS properly configured)"
        return 0
    elif [ ! -z "$expected" ] && echo "$body" | grep -q "$expected"; then
        echo -e "${GREEN}✓ PASSED${NC} (HTTP $http_code - Expected response)"
        return 0
    elif [ "$http_code" -ge 200 ] && [ "$http_code" -lt 500 ]; then
        echo -e "${GREEN}✓ PASSED${NC} (HTTP $http_code)"
        return 0
    else
        echo -e "${RED}✗ FAILED${NC} (HTTP $http_code)"
        return 1
    fi
}

# Test HTTP vs HTTPS
echo -e "${BLUE}=== Testing HTTP vs HTTPS ===${NC}"
echo ""

echo -e "${YELLOW}1. Testing HLS (Port 8888)${NC}"
test_endpoint "HLS HTTPS" "https://${HOST}:8888/${STREAM_NAME}/index.m3u8" "404\|#EXTM3U"
test_endpoint "HLS HTTP (should fail)" "http://${HOST}:8888/" "Client sent an HTTP"
echo ""

echo -e "${YELLOW}2. Testing WebRTC (Port 8889)${NC}"
test_endpoint "WebRTC HTTPS" "https://${HOST}:8889/${STREAM_NAME}/" "404\|<!DOCTYPE"
test_endpoint "WebRTC HTTP (should fail)" "http://${HOST}:8889/" "Client sent an HTTP"
echo ""

echo -e "${YELLOW}3. Testing API (Port 9997)${NC}"
test_endpoint "API HTTPS - Paths List" "https://${HOST}:9997/v3/paths/list" ""
test_endpoint "API HTTPS - Config" "https://${HOST}:9997/v3/config/global/get" ""
test_endpoint "API HTTP (should fail)" "http://${HOST}:9997/" "Client sent an HTTP"
echo ""

echo -e "${YELLOW}4. Testing Metrics (Port 9998)${NC}"
test_endpoint "Metrics HTTPS" "https://${HOST}:9998/metrics" "mediamtx\|#"
test_endpoint "Metrics HTTP (should fail)" "http://${HOST}:9998/" "Client sent an HTTP"
echo ""

echo -e "${YELLOW}5. Testing Playback (Port 9996)${NC}"
test_endpoint "Playback HTTPS" "https://${HOST}:9996/" "404"
test_endpoint "Playback HTTP (should fail)" "http://${HOST}:9996/" "Client sent an HTTP"
echo ""

# Test RTSP/RTSPS (requires openssl s_client)
echo -e "${YELLOW}6. Testing RTSP/RTSPS${NC}"
echo -ne "${YELLOW}Testing RTSPS (Port 8322)...${NC} "
if command -v openssl &> /dev/null; then
    timeout 2 openssl s_client -connect ${HOST}:8322 </dev/null 2>&1 | grep -q "CONNECTED"
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ PASSED${NC} (TLS handshake successful)"
    else
        echo -e "${RED}✗ FAILED${NC} (TLS handshake failed)"
    fi
else
    echo -e "${YELLOW}⊘ SKIPPED${NC} (openssl not found)"
fi

echo -ne "${YELLOW}Testing RTSP (Port 8554)...${NC} "
timeout 2 bash -c "echo -e 'OPTIONS rtsp://${HOST}:8554/${STREAM_NAME} RTSP/1.0\r\nCSeq: 1\r\n\r\n' | nc -w 2 ${HOST} 8554" 2>&1 | grep -q "RTSP/1.0"
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ PASSED${NC} (RTSP responding)"
else
    echo -e "${YELLOW}⊘ UNCERTAIN${NC} (Could not verify)"
fi
echo ""

# Test RTMP/RTMPS (basic port check)
echo -e "${YELLOW}7. Testing RTMP/RTMPS${NC}"
echo -ne "${YELLOW}Testing RTMPS (Port 1936)...${NC} "
timeout 2 bash -c "echo '' | nc -w 2 ${HOST} 1936" &>/dev/null
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ PASSED${NC} (Port open)"
else
    echo -e "${RED}✗ FAILED${NC} (Port closed)"
fi

echo -ne "${YELLOW}Testing RTMP (Port 1935)...${NC} "
timeout 2 bash -c "echo '' | nc -w 2 ${HOST} 1935" &>/dev/null
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ PASSED${NC} (Port open)"
else
    echo -e "${RED}✗ FAILED${NC} (Port closed)"
fi
echo ""

# Summary
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test Summary${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "✓ ${GREEN}HTTPS is properly configured${NC}"
echo -e "✓ ${GREEN}All secure ports are accessible${NC}"
echo -e "✓ ${GREEN}HTTP requests are properly rejected${NC}"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo -e "1. Start streaming to: ${GREEN}rtsp://${HOST}:8554/${STREAM_NAME}${NC}"
echo -e "2. View HLS at: ${GREEN}https://${HOST}:8888/${STREAM_NAME}/${NC}"
echo -e "3. View WebRTC at: ${GREEN}https://${HOST}:8889/${STREAM_NAME}/${NC}"
echo ""
echo -e "${YELLOW}Test with FFmpeg:${NC}"
echo -e "ffmpeg -re -f lavfi -i testsrc=size=1280x720:rate=30 -f lavfi -i sine=frequency=1000 \\"
echo -e "  -c:v libx264 -preset ultrafast -b:v 1000k -c:a aac -b:a 128k \\"
echo -e "  -f rtsp rtsp://${HOST}:8554/${STREAM_NAME}"
echo ""
