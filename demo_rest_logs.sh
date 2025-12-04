#!/bin/bash

# Demo script to show REST API communication with server logs
# This demonstrates that clients communicate via REST API

echo "=========================================="
echo "REST API Communication Demo"
echo "=========================================="
echo ""
echo "This demo will:"
echo "  1. Start the server (showing server-side logs)"
echo "  2. Make REST API calls (showing requests/responses)"
echo "  3. Server logs will show each incoming request"
echo ""
echo "Press Ctrl+C to stop the demo"
echo ""
read -p "Press Enter to start..."

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Kill any existing server
lsof -ti:8080 | xargs kill -9 2>/dev/null
sleep 1

# Start server in background with logs visible
echo -e "${YELLOW}Starting server (watch for incoming requests below)...${NC}"
echo ""
gleam run -m server &
SERVER_PID=$!

# Wait for server to start
sleep 3

echo ""
echo -e "${GREEN}=========================================="
echo -e "Server is ready! Making REST API calls..."
echo -e "==========================================${NC}"
echo ""
sleep 2

# Test 1: Register user
echo -e "${BLUE}[CLIENT] Sending: POST /users (username=demo_user)${NC}"
RESPONSE=$(curl -s -X POST http://localhost:8080/users -d "username=demo_user")
echo -e "${GREEN}[CLIENT] Response: $RESPONSE${NC}"
echo ""
sleep 2

# Test 2: Create subreddit
echo -e "${BLUE}[CLIENT] Sending: POST /subreddits (name=demo, user_id=user_demo_user)${NC}"
RESPONSE=$(curl -s -X POST http://localhost:8080/subreddits -d "user_id=user_demo_user" -d "name=demo" -d "description=Demo subreddit")
echo -e "${GREEN}[CLIENT] Response: $(echo $RESPONSE | head -c 100)...${NC}"
echo ""
sleep 2

# Test 3: Join subreddit
echo -e "${BLUE}[CLIENT] Sending: PUT /users/user_demo_user/subscriptions/r_demo${NC}"
RESPONSE=$(curl -s -X PUT http://localhost:8080/users/user_demo_user/subscriptions/r_demo)
echo -e "${GREEN}[CLIENT] Response: $RESPONSE${NC}"
echo ""
sleep 2

# Test 4: Create post
echo -e "${BLUE}[CLIENT] Sending: POST /subreddits/r_demo/posts${NC}"
RESPONSE=$(curl -s -X POST http://localhost:8080/subreddits/r_demo/posts \
  -d "user_id=user_demo_user" \
  -d "title=Demo Post" \
  -d "content=This demonstrates REST API communication")
echo -e "${GREEN}[CLIENT] Response: $(echo $RESPONSE | head -c 100)...${NC}"
echo ""
sleep 2

# Test 5: Get feed
echo -e "${BLUE}[CLIENT] Sending: GET /users/user_demo_user/feed${NC}"
RESPONSE=$(curl -s http://localhost:8080/users/user_demo_user/feed)
echo -e "${GREEN}[CLIENT] Response: $(echo $RESPONSE | head -c 100)...${NC}"
echo ""
sleep 2

# Test 6: Health check
echo -e "${BLUE}[CLIENT] Sending: GET /health${NC}"
RESPONSE=$(curl -s http://localhost:8080/health)
echo -e "${GREEN}[CLIENT] Response: $RESPONSE${NC}"
echo ""

echo ""
echo -e "${GREEN}=========================================="
echo -e "✓ Demo Complete!"
echo -e "==========================================${NC}"
echo ""
echo "Summary of what happened:"
echo "  • Server received 6 REST API requests (shown above as '→ METHOD /path')"
echo "  • Server sent 6 REST API responses (shown above as '← ✓ STATUS')"
echo "  • Client made HTTP calls using curl (shown as [CLIENT] lines)"
echo "  • All communication was via REST API over HTTP"
echo ""

# Cleanup
sleep 2
echo "Stopping server..."
kill $SERVER_PID 2>/dev/null
wait $SERVER_PID 2>/dev/null
echo "Done!"
