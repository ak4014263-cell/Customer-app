# Customer App - Backend Migration Status

## ✅ Files Created (New Backend Integration)

### 1. API Configuration
- ✅ `lib/services/api_config.dart` - All API endpoints and base URLs
- ✅ `lib/services/api_service.dart` - HTTP client with automatic token refresh
- ✅ `lib/services/socket_service.dart` - Socket.IO for real-time updates
- ✅ `lib/services/auth_service_new.dart` - New auth replacing Firebase Auth

### 2. Dependencies Updated
- ✅ `pubspec.yaml` - Added `http` and `socket_io_client`
- ✅ `pubspec.yaml` - Removed Firebase Auth, Firestore, Storage, Realtime DB
- ✅ `pubspec.yaml` - Kept Firebase Messaging (for FCM push)

### 3. Preferences Updated
- ✅ `lib/utils/preferences.dart` - Added `accessToken`, `refreshToken`, `userId` keys

---

## 🔄 Migration Steps Needed

### Step 1: Update Dependencies
```bash
cd customer
flutter pub get
```

### Step 2: Update Firebase Initialization (main.dart)
Remove Firestore, Auth, Database initialization. Keep only FCM:

```dart
// OLD
await Firebase.initializeApp();
await FirebaseFirestore.instance.settings = Settings(cacheSizeBytes: ...);
await FirebaseAuth.instance.setSettings(...);

// NEW  
await Firebase.initializeApp(); // Keep for FCM
// Remove Firestore/Auth initialization
```

### Step 3: Replace Authentication Screens

#### Login/OTP Screen
Replace Firebase Auth calls with AuthServiceNew:

**OLD:**
```dart
await FirebaseAuth.instance.verifyPhoneNumber(...);
```

**NEW:**
```dart
final authService = AuthServiceNew();
await authService.sendOTP(phoneNumber);
await authService.verifyOTP(phoneNumber: phone, otp: code, firstName: name);
```

### Step 4: Replace Firestore Queries

#### Get Vendors
**OLD:**
```dart
FirebaseFirestore.instance
  .collection('vendors')
  .where('active', isEqualTo: true)
  .snapshots()
```

**NEW:**
```dart
final api = ApiService();
final response = await api.get('/vendors', queryParams: {
  'latitude': lat.toString(),
  'longitude': lng.toString(),
  'limit': '50',
});

if (api.isSuccess(response)) {
  final data = api.parseResponse(response);
  final vendors = (data['items'] as List)
      .map((json) => VendorModel.fromJson(json))
      .toList();
}
```

#### Create Order
**OLD:**
```dart
await FirebaseFirestore.instance
  .collection('orders')
  .add(orderData);
```

**NEW:**
```dart
final api = ApiService();
final response = await api.post('/orders', orderData);

if (api.isSuccess(response)) {
  final data = api.parseResponse(response);
  
  if (data['paymentRequired'] == true) {
    // Open Cashfree payment with data['paymentSessionId']
    await processCashfreePayment(data['paymentSessionId'], data['gatewayOrderId']);
  }
}
```

### Step 5: Replace Firebase Storage Upload

**OLD:**
```dart
final ref = FirebaseStorage.instance.ref().child('images/$filename');
await ref.putFile(file);
final url = await ref.getDownloadURL();
```

**NEW:**
```dart
final api = ApiService();
final response = await api.uploadFile(file);

if (api.isSuccess(response)) {
  final data = api.parseResponse(response);
  final url = data['url']; // http://localhost:4000/uploads/...
}
```

### Step 6: Replace Firebase Realtime DB with Socket.IO

**OLD:**
```dart
FirebaseDatabase.instance
  .ref('order/${orderId}')
  .onValue
  .listen((event) { ... });
```

**NEW:**
```dart
final socket = SocketService();
await socket.connect();

// Subscribe to order updates
socket.subscribeToRooms(['order:$orderId', 'user:$userId']);

// Listen for updates
socket.onOrderUpdate((data) {
  print('Order updated: $data');
  // Update UI
});

// Listen for driver location
socket.onDriverLocation((data) {
  print('Driver at: ${data['latitude']}, ${data['longitude']}');
  // Update map
});
```

### Step 7: Update Payment Flow (Cashfree)

```dart
Future<void> processOrderPayment(String orderId) async {
  final api = ApiService();
  
  // 1. Create payment
  final createResponse = await api.post('/payments/cashfree/create', {
    'purpose': 'order',
    'orderId': orderId,
  });
  
  if (api.isSuccess(createResponse)) {
    final data = api.parseResponse(createResponse);
    
    // 2. Open Cashfree SDK (use flutter_cashfree_pg_sdk)
    // ... Cashfree payment flow
    
    // 3. Verify after payment
    final verifyResponse = await api.post('/payments/cashfree/verify', {
      'gatewayOrderId': data['gatewayOrderId'],
    });
    
    if (api.isSuccess(verifyResponse)) {
      final result = api.parseResponse(verifyResponse);
      
      if (result['status'] == 'PAID') {
        // Payment successful!
        return;
      }
    }
  }
}
```

---

## 📝 Files That Need Manual Updates

### Authentication
- [ ] `lib/app/auth/login_screen.dart`
- [ ] `lib/app/auth/otp_screen.dart`
- [ ] `lib/app/auth/signup_screen.dart`

### Order Flow
- [ ] `lib/app/order/create_order_screen.dart`
- [ ] `lib/app/order/order_detail_screen.dart`
- [ ] `lib/app/order/order_tracking_screen.dart`
- [ ] `lib/app/order/order_list_screen.dart`

### Vendor/Product
- [ ] `lib/app/vendor/vendor_list_screen.dart`
- [ ] `lib/app/vendor/vendor_detail_screen.dart`
- [ ] `lib/app/product/product_detail_screen.dart`

### Profile
- [ ] `lib/app/profile/profile_screen.dart`
- [ ] `lib/app/profile/edit_profile_screen.dart`
- [ ] `lib/app/profile/addresses_screen.dart`

### Services (Replace Firestore calls)
- [ ] `lib/services/catalog_api.dart`
- [ ] `lib/services/menu_api.dart`
- [ ] `lib/services/otp_api.dart`
- [ ] `lib/services/driver_tracking_api.dart`

### Wallet
- [ ] `lib/app/wallet/wallet_screen.dart`
- [ ] `lib/app/wallet/topup_screen.dart`

### Chat
- [ ] `lib/app/chat/chat_screen.dart`

### Dine-in
- [ ] `lib/app/dinein/booking_screen.dart`

---

## 🔧 Configuration Updates

### 1. Update API Base URL

In `lib/services/api_config.dart`, change based on your environment:

```dart
// Development (Android Emulator)
static const String baseUrl = "http://10.0.2.2:4000/api/v1";

// Development (iOS Simulator)
// static const String baseUrl = "http://localhost:4000/api/v1";

// Development (Physical Device - use your computer's IP)
// static const String baseUrl = "http://192.168.1.100:4000/api/v1";

// Production
// static const String baseUrl = "https://api.yourdomain.com/api/v1";
```

### 2. FCM Token Registration

Add to app initialization (after login):

```dart
// In main.dart or after successful login
final authService = AuthServiceNew();
// Token is automatically registered in authService during login
```

---

## ✅ Testing Checklist

### Authentication
- [ ] Phone OTP signup
- [ ] Phone OTP login
- [ ] Email login (if applicable)
- [ ] Auto-login on app restart
- [ ] Logout

### Browse & Order
- [ ] View nearby vendors
- [ ] View vendor menu
- [ ] Add to cart
- [ ] Apply coupon
- [ ] Create order
- [ ] Payment (Cashfree)
- [ ] Payment verification

### Real-time Updates
- [ ] Order status updates (Socket.IO)
- [ ] Driver location on map (Socket.IO)
- [ ] Push notifications (FCM)

### Profile
- [ ] View profile
- [ ] Edit profile
- [ ] Add/edit/delete addresses
- [ ] Upload profile picture

### Wallet
- [ ] View balance
- [ ] Top-up wallet
- [ ] Transaction history

### Other Features
- [ ] Favorites (add/remove)
- [ ] Reviews (submit, view)
- [ ] Chat with restaurant/driver
- [ ] Dine-in booking
- [ ] Gift card purchase/redeem
- [ ] Order history

---

## 🚀 Quick Start for Developers

1. **Install dependencies:**
   ```bash
   cd customer
   flutter pub get
   ```

2. **Start backend:**
   ```bash
   cd ../backend
   # Make sure MySQL is running in XAMPP
   npm run start:dev
   ```

3. **Update API URL:**
   - Edit `lib/services/api_config.dart`
   - Use `http://10.0.2.2:4000/api/v1` for Android emulator

4. **Replace authentication:**
   - Find all `FirebaseAuth` usage
   - Replace with `AuthServiceNew`

5. **Replace Firestore:**
   - Find all `FirebaseFirestore` usage
   - Replace with `ApiService` calls

6. **Replace Storage:**
   - Find all `FirebaseStorage` usage
   - Replace with `ApiService.uploadFile()`

7. **Replace Realtime DB:**
   - Find all `FirebaseDatabase` usage
   - Replace with `SocketService`

8. **Test on emulator:**
   ```bash
   flutter run
   ```

---

## 📞 Backend API Quick Reference

**Base URL:** `http://10.0.2.2:4000/api/v1` (Android emulator)

### Auth
```
POST /auth/otp/send
POST /auth/otp/verify
POST /auth/login
POST /auth/logout
GET /auth/me
```

### Vendors
```
GET /vendors?latitude={lat}&longitude={lng}
GET /vendors/{id}
```

### Products
```
GET /products?vendorId={id}
GET /products/{id}
```

### Orders
```
POST /orders/quote
POST /orders
GET /orders
GET /orders/{id}
POST /orders/{id}/cancel
GET /orders/{id}/driver-location
```

### Payments
```
POST /payments/cashfree/create
POST /payments/cashfree/verify
```

### Profile
```
GET /users/me
PUT /users/me
GET /users/me/addresses
POST /users/me/addresses
POST /users/me/fcm-token
```

### More endpoints in `backend/API_DOCUMENTATION.md`

---

## 🐛 Known Issues & Solutions

### "Connection refused"
- Backend not running → Start backend: `npm run start:dev`
- Wrong URL → Use `10.0.2.2:4000` for Android emulator
- MySQL not running → Start MySQL in XAMPP

### "Unauthorized 401"
- Token expired → Automatic refresh in `ApiService`
- Not logged in → Redirect to login screen

### "Socket not connecting"
- Check token is valid
- Check backend WebSocket is accessible
- Check CORS settings in backend

---

## 📱 Next Steps

1. ✅ Backend services created
2. ⏳ Update authentication screens
3. ⏳ Update vendor/product screens
4. ⏳ Update order flow
5. ⏳ Test all features
6. ⏳ Repeat for Driver app
7. ⏳ Update Laravel admin panel
8. ⏳ Deploy to production

---

**🎉 Core services are ready! Now integrate them into your existing screens.**

For detailed examples, see `../FLUTTER_APP_MIGRATION.md`
