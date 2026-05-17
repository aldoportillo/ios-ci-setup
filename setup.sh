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
