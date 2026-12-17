# BMP Pharmacies — Customer App Flutter Starter v0.1

واجهة أولية لتطبيق العملاء على Android، باللغة العربية واتجاه RTL، بهوية BMP الكحلي والذهبي والبيج.

## التشغيل محليًا
1. ثبّت Flutter SDK وAndroid Studio.
2. افتح مجلد المشروع في Android Studio أو VS Code.
3. نفّذ:
   ```bash
   flutter pub get
   flutter run
   ```
4. لإنشاء APK تجريبي بعد تثبيت Android toolchain:
   ```bash
   flutter build apk --debug
   ```

## الشاشات الموجودة
- الرئيسية واختيار فرع خسرو/حيدر.
- المتجر والبحث والتصنيفات.
- سلة تفاعلية وتحديد طريقة الاستلام والدفع.
- شاشة الروشتة (زر تجريبي، لم يتم ربط الكاميرا/الملفات).
- حساب العميل ونموذج طلب OTP تجريبي.

## حدود هذه النسخة
- بيانات المنتجات والأسعار محلية وتجريبية.
- لا يوجد Backend/API integration.
- OTP وSMS غير متصلين بمزود فعلي.
- الدفع الإلكتروني غير متصل ببوابة دفع.
- لا يتم إنشاء طلبات حقيقية أو حجز مخزون.
- رفع الروشتة والكاميرا واختيار الملفات لم يتم تفعيلها بعد.
- لا يوجد Customer Club ledger أو حساب نقاط فعلي.
- لا تُستخدم هذه النسخة في تشغيل صيدلية أو صرف دواء قبل استكمال المراجعات والربط والاختبارات.

## الخطوة التالية
ربط التطبيق بـ BMP Backend عبر API client، ثم تفعيل OTP الحقيقي، الكتالوج والمخزون حسب الفرع، إنشاء الطلبات، رفع الروشتات الآمن، والدفع الإلكتروني.


## v0.2 — API integration foundation
- Added a configurable HTTP API client using `BMP_API_BASE_URL`.
- Added customer OTP request/verify calls for `/auth/otp/request` and `/auth/otp/verify`.
- Added catalog API client for `/catalog/products` and `/catalog/categories`.
- Added customer OTP screen with phone normalization for Egyptian mobile format.
- Added Product JSON mapping for catalog responses.

### Configure API base URL
```bash
flutter run --dart-define=BMP_API_BASE_URL=http://10.0.2.2:3000
```
For a physical Android phone, use the computer's reachable LAN IP or the deployed HTTPS API URL. Do not use `localhost` on the phone to refer to the development computer.

### Important integration status
The current BMP backend deliberately returns HTTP 503 for OTP request/verification until an SMS provider and secure OTP flow are configured. Customer profile and address endpoints are also intentionally disabled pending customer JWT/session and ownership enforcement. The app now calls the OTP endpoints, but real login cannot succeed until those backend dependencies are implemented. Catalog API is available in the backend codebase, but requires a running server and populated database. No production credentials are included.

The shop screen attempts to load up to 60 products from the API when `BMP_API_BASE_URL` is configured. If the server is unavailable, it clearly falls back to demo products.


## v0.3 — Address book, prescription capture, order API foundation
- Added customer address entry and selection UI (currently local demo state only).
- Added camera/gallery image selection and preview for prescriptions using `image_picker`.
- Added `OrderService` with request payload matching the documented BMP `POST /orders` contract.
- Added authenticated HTTP request support and multipart upload helper.
- Order creation and prescription upload remain unavailable until customer JWT, address APIs, and a secure prescription upload/review endpoint are implemented on the backend.
- Backend customer and order routes currently return HTTP 503 by design. No real order is submitted from this version.


## v0.4 — Checkout review and branch lookup
- Added an order-review screen showing cart lines, provisional subtotal, fulfillment, address, payment selection, and branch details.
- Added `BranchService` and branch model matching the backend `GET /branches` response (`id`, `code`, `nameAr`, `nameEn`, `address`, `phone`).
- The review screen intentionally does not submit orders: backend order routes currently return 503 until verified customer authentication/ownership and address persistence are implemented.
- Branch matching is best-effort by Arabic branch name; no branch code is guessed when the API is unavailable or names do not match.
- Online payment remains unavailable until a payment provider and server-side verification are configured.
- Prescription-required products are blocked from this demo checkout until pharmacist review is supported.


## v0.5 — Secure customer session foundation
- Added `flutter_secure_storage` session storage for access token and verified phone number.
- Added app session state restoration on launch and sign-out from the account screen.
- OTP verification now accepts only a server response containing `accessToken`, `access_token`, or `token`; otherwise it reports that no authenticated session was created.
- The current backend OTP endpoints are still intentionally HTTP 503 until an SMS/OTP provider and secure verification implementation are configured. Therefore real customer login is not yet available.
- Customer profile/address/order APIs remain gated until backend JWT validation and ownership checks are implemented. Do not treat locally stored address data as server-synced.
- Never use a hardcoded OTP or bypass verification in production.


## v0.6 — Cart integrity, authenticated checkout foundation, order history UI
- Cart now retains the exact Product objects added from the live catalog; checkout no longer silently rebuilds the cart from demo-only products.
- Product price parsing accepts numeric JSON values and numeric strings.
- Checkout maps fulfillment/payment values to backend enums (`delivery`/`pickup`, `cash`/`online`), resolves the selected active branch code from `GET /branches`, and passes the persisted customer bearer token.
- Delivery submission is blocked while the selected address is only local and has no server-issued address ID.
- Added customer order-history screen and API client call. It will show a clear error until the corresponding authenticated backend endpoint is implemented.
- Backend order creation still returns HTTP 503 by design; no order is represented as successful unless the server returns a success response.
- Online payment is not enabled by this release; payment provider setup and server-side callbacks are still required.


## Build an Android APK (GitHub Actions)
This source bundle currently does not include generated Android platform files. The included workflow `.github/workflows/build-android-apk.yml` generates the Android platform scaffold, installs dependencies, runs `flutter analyze`, builds a release APK, and uploads it as a workflow artifact.

To use it:
1. Create a private GitHub repository and upload the contents of this project.
2. Open the repository's Actions tab.
3. Run **Build BMP Android APK** using **Run workflow** (or push to `main`).
4. If the workflow succeeds, open that run and download the `BMP-Customer-App-APK` artifact.

The APK is not included in this ZIP because no Flutter/Dart SDK or Android build toolchain is available in the current file-generation environment. The workflow may expose compile or dependency issues that must be fixed before an APK can be produced. No APK build has been run or verified here.
