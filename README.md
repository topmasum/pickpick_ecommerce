<div align="center">

<img src="assets/images/pickpick.png" alt="Pick Pick logo" width="110" />

# Pick Pick

**A single-vendor fashion e-commerce app for Bangladesh: Android app + website from one Flutter codebase.**

Clothes, shoes, belts and caps with size/color variants, Cash on Delivery checkout,
inside/outside Dhaka delivery charges, customer reviews and a full admin panel.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Cloudinary](https://img.shields.io/badge/Images-Cloudinary-3448C5?logo=cloudinary&logoColor=white)](https://cloudinary.com)
[![Vercel](https://img.shields.io/badge/Web-Vercel-000000?logo=vercel&logoColor=white)](https://pickpick-kohl.vercel.app)

**[🌐 Live website](https://pickpick-kohl.vercel.app)**

</div>

---

## Contents
- [Features](#features)
- [Screenshots](#screenshots)
- [Tech stack](#tech-stack)
- [Project structure](#project-structure)
- [Data model (Firestore)](#data-model-firestore)
- [Getting started](#getting-started)
- [Make yourself admin](#make-yourself-admin)
- [Build & deploy](#build--deploy)
- [Order flow](#order-flow)
- [Security notes](#security-notes)

---

## Features

### 🛍️ Customer
| Area | What it does |
|---|---|
| **Browse** | Hero banner slider, category circles, *New arrivals* (max 5, admin can pin), *Just for you* (recently viewed + suggestions from searches), one row per category, search |
| **Product page** | Photo slideshow, size & color picker, stock status, Add to cart / Buy now |
| **Smart sizes** | Shoes show **every** size with sold-out sizes crossed out; clothing shows **only sizes in stock** |
| **Cart** | Works for guests (saved on the device); login is only required to place an order |
| **Checkout** | **Cash on Delivery**, separate delivery charge for **inside / outside Dhaka**, prices re-checked against the live catalog |
| **My Orders** | Live status tracking (Pending → Confirmed → Shipped → Delivered), cancel while pending |
| **Reviews** | Rate delivered items (1–5 ★ + comment) from *My Orders*; product page shows the average, star breakdown and swipeable review cards |
| **Account** | Email/password or **Google** login, profile, saved name & phone |
| **Look & feel** | Bold purple–pink theme, **dark mode** (System / Light / Dark), animations, Poppins font, responsive phone → desktop |

### 🧑‍💼 Admin panel (`/admin`)
| Page | What it does |
|---|---|
| **Dashboard** | Pending orders, product count, low-stock count (≤3), delivery charges, quick actions, live **new-order badge & alert** |
| **Analytics** | Sales per day (month view), monthly overview for the year, best-selling products, best & worst rated products |
| **Orders** | Filter by status, search by order #, phone or name; confirm / ship / deliver / cancel. **Stock is reduced on confirm** and restored on cancel |
| **Products** | Add/edit with up to 8 photos, variants (size + color + stock + optional own price + SKU), **Quick add sizes** presets, show/hide, pin to *New arrivals* |
| **Categories** | Picture, display order, "show sold-out sizes" switch (shoes vs clothing) |
| **Banners** | Home slider banners with optional link to a category |
| **Reviews** | Every review with product, customer, stars, comment and order link; delete spam |
| **Delivery charges** | Inside Dhaka / outside Dhaka prices |

Responsive admin: sidebar on desktop, drawer + page title in the top bar on phones.

---

## Screenshots

### Customer app
| Home | Category | Cart |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.jpg" width="230" alt="Home: banner slider, categories, new arrivals"/> | <img src="docs/screenshots/category.jpg" width="230" alt="Shoes category with sizes on each card"/> | <img src="docs/screenshots/cart.jpg" width="230" alt="Cart with quantity stepper and checkout"/> |

### Admin panel
| Analytics | Products | Banners | Reviews |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/admin-analytics.jpg" width="190" alt="Analytics: monthly totals and daily sales"/> | <img src="docs/screenshots/admin-products.jpg" width="190" alt="Product list with visibility and New-arrival pin"/> | <img src="docs/screenshots/admin-banners.jpg" width="190" alt="Home banner manager"/> | <img src="docs/screenshots/admin-reviews.jpg" width="190" alt="All customer reviews with star filters"/> |

<sub>Screenshots: Android, dark theme.</sub>

---

## Tech stack

| Layer | Used |
|---|---|
| App | **Flutter** (Dart 3), Material 3 |
| State | `provider` (auth, cart, history, theme) |
| Navigation | `go_router` with login/admin guards, clean web URLs (`/product/123`) |
| Backend | **Firebase Authentication** (email + Google), **Cloud Firestore** with security rules |
| Google login | Popup on web, native account picker (`google_sign_in`) on Android |
| Images | **Cloudinary** (unsigned upload preset, automatic resizing via URL transformations) |
| Local storage | `shared_preferences` (cart, recently viewed, theme) |
| Hosting | **Vercel** (web), APK for Android |

---

## Project structure

```
lib/
├── main.dart                 # Firebase init, providers
├── app.dart                  # MaterialApp + light/dark theme switching
├── core/
│   ├── constants.dart        # app name, collection names, delivery zones
│   ├── router.dart           # all routes + login/admin redirects
│   ├── theme.dart            # colors, gradients, light & dark ThemeData
│   └── utils/formatters.dart # ৳ price format, dates, error text
├── models/                   # Product (variants), Order, Category, Review, Banner, UserProfile, CartItem
├── providers/                # AuthProvider, CartProvider, HistoryProvider, ThemeProvider
├── services/                 # Firestore / Auth / Cloudinary / analytics / reviews
├── screens/
│   ├── customer/             # home, product detail, cart, checkout, my orders, profile
│   ├── auth/                 # login, register
│   └── admin/                # shell, dashboard, analytics, orders, products, categories, banners, reviews, delivery
└── widgets/                  # product card, banner slider, review section, UI kit ...
web/vercel.json               # SPA routing + Firebase auth proxy for Vercel
firestore.rules               # Firestore security rules
```

---

## Data model (Firestore)

| Collection | Contents |
|---|---|
| `users/{uid}` | name, email, phone, `role` (`customer` / `admin`) |
| `products/{id}` | name, description, categoryId, images, basePrice, `variants[]` (size, color, stock, price, sku), `isActive`, `isNewArrival` |
| `products/{id}/reviews/{uid}` | rating 1–5, comment, userName, orderId (one review per customer per product) |
| `categories/{id}` | name, image, sortOrder, `showAllSizes` |
| `banners/{id}` | image, title, subtitle, categoryId, sortOrder, isActive |
| `orders/{id}` | userId, items, productIds, shipping, deliveryZone, deliveryCharge, subtotal, total, `status`, `seenByAdmin` |
| `settings/delivery` | `inside_dhaka`, `outside_dhaka` |

**Composite indexes** (Firestore → Indexes):
- `products`: `isActive` ↑, `createdAt` ↓
- `orders`: `userId` ↑, `createdAt` ↓
- `orders`: `seenByAdmin` ↑, `createdAt` ↓

---

## Getting started

### Prerequisites
- Flutter SDK (Dart ^3.11) and Android Studio
- A Firebase project, a Cloudinary account
- Node.js (only for deploying the website with the Vercel CLI)

### 1. Clone & install
```bash
git clone https://github.com/topmasum/pickpick_ecommerce.git
cd pickpick_ecommerce
flutter pub get
```

### 2. Firebase
1. Create a Firebase project and enable **Authentication → Email/Password** and **Google**.
2. Create a **Cloud Firestore** database.
3. Connect the app (creates `lib/firebase_options.dart` and `android/app/google-services.json`):
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
4. Add your debug/release **SHA-1** to the Android app in Firebase (needed for Google login):
   ```bash
   cd android && ./gradlew signingReport
   ```
5. Publish the rules from [`firestore.rules`](firestore.rules) and create the indexes listed above.
6. In Firestore create `settings/delivery` with numbers `inside_dhaka` and `outside_dhaka`.

### 3. Cloudinary
1. Settings → Upload → **Add upload preset** → Signing mode **Unsigned**, folder e.g. `pickpick/products`.
2. Put your cloud name and preset name in `lib/services/cloudinary_services.dart`.

### 4. Run
```bash
flutter run                                   # phone / emulator
flutter run -d web-server --web-port 5000     # website at http://localhost:5000
```

---

## Make yourself admin
1. Register in the app.
2. Firebase console → Firestore → `users/{your uid}` → change `role` to **`admin`**.
3. Restart the app and open the **Admin panel** from the My account page (or go to `/admin` on the website).

> The security rules prevent anyone from making themselves admin from the app.

---

## Build & deploy

### Android APK
```bash
flutter build apk --release
# -> build/app/outputs/flutter-apk/app-release.apk
```
App icon: generated from `assets/icon/` with `dart run flutter_launcher_icons`.

> The release build is currently signed with the debug key. Before publishing on Play Store,
> create an upload key and add its SHA-1 to Firebase.

### Website (Vercel)
```bash
flutter build web --release
cd build/web
vercel --prod
```
- `web/vercel.json` is copied into the build: it sends every page to `index.html` (so refresh works)
  and forwards `/__/auth/*` to Firebase so Google login works on mobile browsers.
- Add the site's domain to **Firebase → Authentication → Authorized domains**, and
  `https://<your-domain>/__/auth/handler` to the **Web client** OAuth redirect URIs in Google Cloud Console.

---

## Order flow

```
Customer places order ─► PENDING ──(admin calls & confirms)──► CONFIRMED ──► SHIPPED ──► DELIVERED
        │                   │                                     │                         │
        │                   └─ customer or admin can cancel       └─ stock reduced          └─ customer can review
        └─ prices & stock re-checked                                 (restored if cancelled)
```
Sales in Analytics count **confirmed, shipped and delivered** orders (product prices, delivery charge excluded).

---

## Security notes
- Customers can only read/cancel **their own** orders; only admins can change products, categories, banners and settings.
- Reviews can only be written by the customer of a **delivered** order that contains the product.
- Cloudinary uses an **unsigned** preset: restrict allowed formats and max file size in the preset settings,
  or move to signed uploads for production.
- Don't commit private keys or keystores. Firebase web config values in `firebase_options.dart` are not secrets,
  access is protected by the security rules.

---

<div align="center">

Built with Flutter & Firebase by **[Masum Billah](https://github.com/topmasum)**

</div>
