
set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

WORK_DIR="$(pwd)/ios-ci-keys"
SECRETS_FILE="$WORK_DIR/github-secrets.txt"

print_header() {
    echo ""
    echo -e "${BOLD}${BLUE}========================================${NC}"
    echo -e "${BOLD}${BLUE}  iOS CI Setup — $1${NC}"
    echo -e "${BOLD}${BLUE}========================================${NC}"
    echo ""
}

print_step() {
    echo -e "${CYAN}▶ $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_action() {
    echo ""
    echo -e "${YELLOW}${BOLD}ACTION REQUIRED:${NC}"
    echo -e "${YELLOW}$1${NC}"
    echo ""
    read -p "Press Enter when done..."
    echo ""
}

print_header "iOS Distribution Certificate & Provisioning Profile"

mkdir -p "$WORK_DIR"

while [[ -z "$APPLE_EMAIL" ]]; do
    read -p "Apple Developer account email: " APPLE_EMAIL
done
while [[ -z "$FULL_NAME" ]]; do
    read -p "Full Name on Apple Developer account: " FULL_NAME
done
while [[ -z "$BUNDLE_ID" ]]; do
    read -p "App bundle identifier (e.g. com.example.myapp): " BUNDLE_ID
done
while [[ -z "$PROFILE_NAME" ]]; do
    read -p "Desired provisioning profile name (e.g. MyApp GitHub Actions): " PROFILE_NAME
done

echo ""
print_step "Generating a secure password for your .p12 certificate..."
P12_PASSWORD=$(openssl rand -hex 32)
print_success "Password generated"

print_header "Step 2 — Generating Private Key & CSR"

if [ -f "$WORK_DIR/distribution.key" ] && [ -f "$WORK_DIR/distribution.csr" ]; then
    print_success "Existing private key and CSR found — skipping generation"
else
    openssl req -newkey rsa:2048 \
        -keyout "$WORK_DIR/distribution.key" \
        -out "$WORK_DIR/distribution.csr" \
        -subj "/emailAddress=$APPLE_EMAIL/CN=$FULL_NAME/C=US" \
        -nodes 2>/dev/null
    print_success "Private key saved to: $WORK_DIR/distribution.key"
    print_success "CSR saved to: $WORK_DIR/distribution.csr"
fi

print_header "Step 3 — Create Certificate on Apple Developer Portal"

print_action "1. Go to https://developer.apple.com/account/resources/certificates/list
2. Click + to add a new certificate
3. Under Software, select Apple Distribution → Continue
4. Upload the CSR file at: $WORK_DIR/distribution.csr
5. Click Continue → Generate → Download the .cer file
6. Move the downloaded .cer file into: $WORK_DIR/
7. Rename it to distribution.cer if it has a different name"

CER_PATH="$WORK_DIR/distribution.cer"
if [ ! -f "$CER_PATH" ]; then
    echo -e "${RED}Error: distribution.cer not found in $WORK_DIR${NC}"
    echo "Make sure the file is named distribution.cer and is in the right directory."
    exit 1
fi
print_success "distribution.cer found"

print_header "Step 4 — Converting Certificate to .p12"

if [ -f "$WORK_DIR/distribution.p12" ]; then
    print_success "Existing distribution.p12 found — skipping conversion"
else
    openssl x509 -in "$CER_PATH" -inform DER -out "$WORK_DIR/distribution.pem" -outform PEM 2>/dev/null
    openssl pkcs12 -export \
        -inkey "$WORK_DIR/distribution.key" \
        -in "$WORK_DIR/distribution.pem" \
        -out "$WORK_DIR/distribution.p12" \
        -passout pass:"$P12_PASSWORD" 2>/dev/null
    print_success "distribution.p12 created"
fi

print_header "Step 5 — Create App Store Provisioning Profile"

PROFILE_FILENAME="${PROFILE_NAME// /_}.mobileprovision"

print_action "1. Go to https://developer.apple.com/account/resources/profiles/list
2. Click + to add a new profile
3. Under Distribution, select App Store Connect → Continue
4. Select your App ID: $BUNDLE_ID → Continue
5. Select the Apple Distribution certificate you just created → Continue
6. Name it exactly: $PROFILE_NAME → Generate → Download
7. Move the downloaded file into: $WORK_DIR/
8. The file should be named: $PROFILE_FILENAME"

PROFILE_PATH="$WORK_DIR/$PROFILE_FILENAME"

if [ -f "$PROFILE_PATH" ]; then
    print_success "$PROFILE_FILENAME found — skipping download"
else
    echo -e "${RED}Error: $PROFILE_FILENAME not found in $WORK_DIR${NC}"
    echo ""
    echo "Files currently in $WORK_DIR:"
    ls "$WORK_DIR"
    echo ""
    echo "Rename your .mobileprovision file to: $PROFILE_FILENAME and re-run the script."
    exit 1
fi

print_header "Step 6 — Encoding for GitHub Secrets"

CERT_BASE64=$(base64 -i "$WORK_DIR/distribution.p12")
PROFILE_BASE64=$(base64 -i "$PROFILE_PATH")

print_success "Certificate encoded"
print_success "Provisioning profile encoded"

print_header "Step 7 — Writing GitHub Secrets"

cat > "$SECRETS_FILE" << EOF
# GitHub Actions Secrets
# Generated on $(date)
# Add each of these to your repo at:
# Settings → Secrets and variables → Actions → New repository secret

APPLE_CERTIFICATE_BASE64=$CERT_BASE64

APPLE_CERTIFICATE_PASSWORD=$P12_PASSWORD

APPLE_PROVISIONING_PROFILE_BASE64=$PROFILE_BASE64

APPLE_ID=$APPLE_EMAIL
EOF

chmod 600 "$SECRETS_FILE"
print_success "Secrets written to: $SECRETS_FILE"