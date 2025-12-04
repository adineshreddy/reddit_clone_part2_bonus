#!/bin/bash

# Demonstration of Cryptographic Signatures Feature
# This script shows a complete workflow of the bonus implementation

set -e  # Exit on error

echo "=========================================="
echo "Reddit Clone - Cryptographic Signatures"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Step 1: Generate RSA-2048 keys
echo -e "${BLUE}Step 1: Generating RSA-2048 Key Pair${NC}"
echo "Command: openssl genrsa -traditional -out private_key.pem 2048"
openssl genrsa -traditional -out private_key.pem 2048 2>/dev/null
echo "Command: openssl rsa -in private_key.pem -RSAPublicKey_out -out public_key.pem"
openssl rsa -in private_key.pem -RSAPublicKey_out -out public_key.pem 2>/dev/null
echo -e "${GREEN}✓ Generated private_key.pem and public_key.pem${NC}"
echo ""
echo "Public Key:"
cat public_key.pem
echo ""
sleep 2

# Step 2: Start server
echo -e "${BLUE}Step 2: Starting Reddit Clone Server${NC}"
echo "Command: gleam run -m server"
gleam run -m server > server.log 2>&1 &
SERVER_PID=$!
sleep 4
echo -e "${GREEN}✓ Server running on http://localhost:8080 (PID: $SERVER_PID)${NC}"
echo ""
sleep 1

# Cleanup function
cleanup() {
    echo ""
    echo -e "${BLUE}Cleaning up...${NC}"
    kill $SERVER_PID 2>/dev/null || true
    rm -f private_key.pem public_key.pem server.log
    echo -e "${GREEN}✓ Done${NC}"
}
trap cleanup EXIT

# Step 3: Register user with public key
echo -e "${BLUE}Step 3: Registering User with Public Key${NC}"
PUBLIC_KEY=$(cat public_key.pem)
echo "Command: curl -X POST http://localhost:8080/users -d username=alice -d public_key=..."
# URL-encode the public key to preserve + characters in base64
ENCODED_PUBLIC_KEY=$(python3 -c "import urllib.parse; print(urllib.parse.quote('''$PUBLIC_KEY'''))")
USER_RESPONSE=$(curl -s -X POST http://localhost:8080/users \
    -d "username=alice" \
    -d "public_key=$ENCODED_PUBLIC_KEY")
echo "Response:"
echo "$USER_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$USER_RESPONSE"

USER_ID=$(echo $USER_RESPONSE | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
if [ -z "$USER_ID" ]; then
    echo -e "${RED}✗ Failed to register user${NC}"
    exit 1
fi
echo -e "${GREEN}✓ User registered with ID: $USER_ID${NC}"
echo ""
sleep 2

# Step 4: Create subreddit
echo -e "${BLUE}Step 4: Creating Subreddit${NC}"
echo "Command: curl -X POST http://localhost:8080/subreddits -d name=crypto -d description=..."
SUBREDDIT_RESPONSE=$(curl -s -X POST http://localhost:8080/subreddits \
    -d "name=crypto" \
    -d "description=Test subreddit for crypto signatures" \
    -d "user_id=$USER_ID")
echo "Response:"
echo "$SUBREDDIT_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$SUBREDDIT_RESPONSE"

SUBREDDIT_ID=$(echo $SUBREDDIT_RESPONSE | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
if [ -z "$SUBREDDIT_ID" ]; then
    echo -e "${RED}✗ Failed to create subreddit${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Subreddit created with ID: $SUBREDDIT_ID${NC}"
echo ""
sleep 2

# Step 5: Join subreddit
echo -e "${BLUE}Step 5: Joining Subreddit${NC}"
echo "Command: curl -X PUT http://localhost:8080/users/$USER_ID/subscriptions/$SUBREDDIT_ID"
JOIN_RESPONSE=$(curl -s -X PUT "http://localhost:8080/users/$USER_ID/subscriptions/$SUBREDDIT_ID")
echo "Response:"
echo "$JOIN_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$JOIN_RESPONSE"
echo -e "${GREEN}✓ User joined subreddit${NC}"
echo ""
sleep 2

# Step 6: Sign post content
echo -e "${BLUE}Step 6: Creating Digital Signature${NC}"
POST_CONTENT="This is a cryptographically signed post demonstrating RSA-2048 signatures"
echo "Content: $POST_CONTENT"
echo "Command: gleam run -m sign \"$POST_CONTENT\" \"\$(cat private_key.pem)\""
POST_SIGNATURE=$(gleam run -m sign "$POST_CONTENT" "$(cat private_key.pem)" 2>/dev/null | tail -n 1)

if [ "$POST_SIGNATURE" = "SIGNING_FAILED" ] || [ -z "$POST_SIGNATURE" ]; then
    echo -e "${RED}✗ Signature generation failed${NC}"
    exit 1
fi
echo "Signature (base64): ${POST_SIGNATURE:0:80}..."
echo -e "${GREEN}✓ Signature generated successfully${NC}"
echo ""
sleep 2

# Step 7: Create signed post
echo -e "${BLUE}Step 7: Creating Signed Post${NC}"
echo "Command: curl -X POST http://localhost:8080/subreddits/$SUBREDDIT_ID/posts -d ... -d signature=..."
# URL-encode both content and signature for form data to preserve exact bytes
ENCODED_CONTENT=$(python3 -c "import urllib.parse; print(urllib.parse.quote('''$POST_CONTENT'''))")
ENCODED_SIGNATURE=$(python3 -c "import urllib.parse; print(urllib.parse.quote('''$POST_SIGNATURE'''))")
POST_RESPONSE=$(curl -s -X POST "http://localhost:8080/subreddits/$SUBREDDIT_ID/posts" \
    -d "user_id=$USER_ID" \
    -d "title=Demo: Cryptographic Signature" \
    -d "content=$ENCODED_CONTENT" \
    -d "signature=$ENCODED_SIGNATURE")
echo "Response:"
echo "$POST_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$POST_RESPONSE"

POST_ID=$(echo $POST_RESPONSE | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
if [ -z "$POST_ID" ]; then
    echo -e "${RED}✗ Failed to create post${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Post created with ID: $POST_ID${NC}"
echo ""
sleep 2

# Step 8: Get feed and verify signature
echo -e "${BLUE}Step 8: Retrieving Feed with Signature Verification${NC}"
echo "Command: curl http://localhost:8080/users/$USER_ID/feed"
FEED_RESPONSE=$(curl -s "http://localhost:8080/users/$USER_ID/feed")
echo "Feed Response:"
echo "$FEED_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$FEED_RESPONSE"
echo ""

# Check verification status
if echo "$FEED_RESPONSE" | grep -q '"signature_verified":true'; then
    echo -e "${GREEN}✓✓✓ SIGNATURE VERIFIED SUCCESSFULLY! ✓✓✓${NC}"
    echo "The server automatically verified the RSA-2048 signature"
else
    echo -e "${RED}✗ Signature verification failed${NC}"
    exit 1
fi
echo ""
sleep 2

# Step 9: Get public key via API
echo -e "${BLUE}Step 9: Retrieving Public Key via API${NC}"
echo "Command: curl http://localhost:8080/users/$USER_ID/publickey"
PUBKEY_RESPONSE=$(curl -s "http://localhost:8080/users/$USER_ID/publickey")
echo "Response:"
echo "$PUBKEY_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$PUBKEY_RESPONSE"

if echo "$PUBKEY_RESPONSE" | grep -q "BEGIN RSA PUBLIC KEY"; then
    echo -e "${GREEN}✓ Public key retrieved successfully${NC}"
else
    echo -e "${RED}✗ Public key retrieval failed${NC}"
    exit 1
fi
echo ""
sleep 2

# Summary
echo "=========================================="
echo -e "${GREEN}All Tests Passed Successfully!${NC}"
echo "=========================================="
echo ""
echo "Demonstrated Features:"
echo "  ✓ RSA-2048 key pair generation"
echo "  ✓ User registration with public key"
echo "  ✓ Digital signature creation (client-side)"
echo "  ✓ Signed post creation"
echo "  ✓ Automatic signature verification (server-side)"
echo "  ✓ Public key retrieval API"
echo ""
echo "Bonus Requirements Satisfied:"
echo "  ✓ Users provide RSA-2048 public keys upon registration"
echo "  ✓ Posts include digital signatures"
echo "  ✓ API endpoint to retrieve user public keys"
echo "  ✓ Signatures verified when posts are downloaded"
echo ""
echo "Implementation Details:"
echo "  • Library: rsa_keys (Pure Gleam)"
echo "  • Algorithm: RSA-2048 with SHA256"
echo "  • Format: PEM keys, Base64 signatures"
echo "  • Verification: Server-side on feed retrieval"
echo ""
