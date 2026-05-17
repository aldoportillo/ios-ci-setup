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