# Tangzo Customer App - iOS Build Setup

## Bundle ID
`com.tangzo.customer`

## GitHub Repository
https://github.com/ak4014263-cell/Customer-app

## Version
- **Current:** 1.11.0 (Build 36)
- **Platform:** iOS

---

## 🔐 Required GitHub Secrets

Go to: https://github.com/ak4014263-cell/Customer-app/settings/secrets/actions

Add these secrets by clicking **"New repository secret"**:

| Secret Name | Description | Required |
|------------|-------------|----------|
| `IOS_DISTRIBUTION_CERT_P12` | Base64 of Distribution Certificate (.p12) | ✅ Yes |
| `IOS_DISTRIBUTION_CERT_PASSWORD` | Password for .p12 file | ✅ Yes |
| `IOS_PROVISIONING_PROFILE` | Base64 of Provisioning Profile | ✅ Yes |
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect API Key ID | Optional |
| `APP_STORE_CONNECT_API_ISSUER_ID` | App Store Connect Issuer ID | Optional |
| `APP_STORE_CONNECT_API_KEY` | Base64 of .p8 API Key | Optional |

---

## 📝 Setup Steps

### 1. Update Team ID

Edit: `.github/workflows/ExportOptions.plist`

Replace `YOUR_TEAM_ID` with your Apple Developer Team ID.

**Find Team ID:**
- Go to: https://developer.apple.com/account/#/membership
- Look for "Team ID"

### 2. Create Certificates (Apple Developer Portal)

**A. Distribution Certificate:**
1. Go to: https://developer.apple.com/account/resources/certificates/list
2. Click "+" → Choose "Apple Distribution"
3. Upload CSR, download certificate
4. Install, export as .p12 with password
5. Convert to Base64:
   ```bash
   cat distribution.p12 | base64 > cert-base64.txt
   ```
6. Add to GitHub Secrets as `IOS_DISTRIBUTION_CERT_P12`

**B. App ID:**
1. Go to: https://developer.apple.com/account/resources/identifiers/list
2. Click "+" → App IDs → App
3. Description: "Tangzo Customer"
4. Bundle ID: `com.tangzo.customer` (Explicit)
5. Enable capabilities: Push Notifications, etc.
6. Register

**C. Provisioning Profile:**
1. Go to: https://developer.apple.com/account/resources/profiles/list
2. Click "+" → App Store
3. Select App ID: `com.tangzo.customer`
4. Select Distribution Certificate
5. Name: "Tangzo Customer Distribution"
6. Download .mobileprovision file
7. Convert to Base64:
   ```bash
   cat TangzoCustomer.mobileprovision | base64 > profile-base64.txt
   ```
8. Add to GitHub Secrets as `IOS_PROVISIONING_PROFILE`

### 3. Push Workflow to GitHub

```bash
cd "c:\Users\hp\Downloads\foodie-9.1\foodie-9.1\customer"
git add .github/
git add IOS_SETUP.md
git commit -m "Add iOS build workflow"
git push origin master
```

### 4. Run Workflow

1. Go to: https://github.com/ak4014263-cell/Customer-app/actions
2. Click "iOS Build - Customer App"
3. Click "Run workflow"
4. Select branch: master
5. Click "Run workflow" button
6. Wait 15-20 minutes

### 5. Download IPA

After build completes:
1. Go to Actions → Click on completed workflow
2. Scroll to "Artifacts"
3. Download: `tangzo-customer-ios-v1.11.0-build36`
4. Extract .zip to get .ipa file

---

## 🚀 Upload to App Store

### Option 1: Transporter App (Mac)
1. Download Transporter from Mac App Store
2. Drag and drop .ipa file
3. Click "Deliver"

### Option 2: Command Line (Mac)
```bash
xcrun altool --upload-app \
             --type ios \
             --file tangzo-customer-ios.ipa \
             --username YOUR_APPLE_ID \
             --password YOUR_APP_SPECIFIC_PASSWORD
```

### Option 3: Automatic (via workflow)
If you added App Store Connect API secrets, the workflow automatically uploads.

---

## 📱 TestFlight

After upload:
1. Go to: https://appstoreconnect.apple.com/
2. Select "Tangzo Customer"
3. TestFlight tab → Wait for processing (5-10 min)
4. Add testers or submit for review

---

## 🐛 Troubleshooting

**Build Fails: "Code signing error"**
- Check all secrets are correctly added
- Verify Team ID in ExportOptions.plist
- Ensure profile name matches: "Tangzo Customer Distribution"

**Upload Fails**
- Ensure provisioning profile is for Distribution (not Development)
- Check certificate hasn't expired

**"No such file: Runner.ipa"**
- Check build logs for Xcode errors
- May need to fix iOS-specific code issues

---

## 📞 Support

- GitHub Actions logs: https://github.com/ak4014263-cell/Customer-app/actions
- Apple Developer Portal: https://developer.apple.com/account
- App Store Connect: https://appstoreconnect.apple.com

