# OpenDoors: app information for backend integration

Prepared 6 December 2026 from the current Flutter source, the backend payment/chat handoff, and product answers relayed by the user. This packet supplies the app-side information requested by backend. Examples are sanitized; credentials, production access and live delivery are not included or verified.

## 1. Confirmed booking rules

| Item | Confirmed rule |
| --- | --- |
| Charging unit | Property price is per night. Check-in on the 24th and checkout on the 25th is one night. Exclude checkout day. |
| Date calculation | Use calendar-date difference across month, year and leap-day boundaries. The overnight app flow rejects incomplete, reversed and zero-night stays. A separate day-use product has not been defined. |
| Commission | Deduct 10% from the host's accommodation earnings only. Do not add a guest commission surcharge or take commission on other fees. Commission before/after coupon discounts remains unconfirmed. |
| Tax | Zero for new bookings for now. |
| Free listing allowance | Three listing records, including unpublished/inactive listings. Deletion frees a slot. Enforce this atomically on the server; client checks are only a UX guard. |
| Referral benefit | NGN1500 credited to the referrer when the friend joins; NGN2000 off the friend's first booking. NGN3500 is the combined benefit. Eligibility and attribution mechanics still need a contract. |

Referral source: [OpenDoors User, row 48](https://docs.google.com/spreadsheets/d/1k_sBjp9Hu8UFhKJD4g4-zH9tRC-gAW4p_rrcS_JIU1E/edit?gid=327900788#gid=327900788&range=D48), confirmed by the user.

### Worked booking example

Illustrative inputs with no coupon, wallet contribution, party fee or caution fee:

```json
{
  "nightly_accommodation_ngn": "50000.00",
  "check_in": "2026-12-24",
  "check_out": "2026-12-25",
  "nights": 1,
  "accommodation_subtotal_ngn": "50000.00",
  "tax_ngn": "0.00",
  "guest_total_ngn": "50000.00",
  "host_commission_ngn": "5000.00",
  "host_accommodation_earnings_ngn": "45000.00"
}
```

The example expresses the confirmed rule; these explanatory field names are not an existing API contract. No real property/test fixture has been supplied. Backend must obtain the nightly price from its own property record and calculate the quote, charge and settlement itself.

### Product decisions still outstanding

- Whether caution/party fees are collected, applicability, and refunds. “Exclude tax” did not resolve those fees.
- Whether partial wallet payment is allowed; wallet debit, reversal and refund timing.
- Coupon validation, discount order and whether commission applies before or after an accommodation discount.
- Currency rounding and any minimum/maximum charge.

Please do not infer these rules from existing client calculations. Keep unsupported combinations unavailable until agreed.

### Current app booking request

Current endpoint: `POST /user_api/u_book.php`.

Relevant existing wire keys are:

```text
prop_id, uid, check_in, check_out,
subtotal, total, total_day,
cou_amt, wall_amt, transaction_id,
prop_price, p_method_id, tax, noguest
```

**The wire key is `total_day` (singular)**; the Dart argument is named `totalDays`. The updated app supplies the checkout-exclusive number of nights. Tax from the new-booking review is zero. Guest/contact fields and booking notes are also submitted.

All client totals, prices, discounts, wallet amounts and payment IDs are untrusted input. Backend must validate availability, calculate the trusted price, authorize wallet use and establish payment status itself. Client values must not authorize a charge or a paid booking.

The backend handoff currently documents `BOOKING_PRICING_UNAVAILABLE` for booking checkout. App Paystack booking checkout remains unavailable. Please supply the trusted quote/booking initialization contract and confirm deployment before it is enabled.

## 2. Exact Firestore schema

### User-ID mapping

Chat IDs use `UserLogin.id` from the OpenDoors backend, normalized to a string. That same value is passed into the Firestore profile document as `uid` and is its document ID.

This is the app's data mapping, **not proof that Firebase Authentication UID equals the backend ID**. Confirm the deployed Firestore security rules, authentication mechanism and server-side authorization mapping.

### Conversation path and example

```text
opendoors_chats/{chat_id}

{
  participants: ["12", "34"],
  lastMessage: "Is this property available?",
  lastMessageSenderId: "12",
  lastTimestamp: <Firestore Timestamp>
}
```

Room ID generation sorts the two user-ID **strings lexicographically** and joins them with `_`. Examples: `12` and `34` produce `12_34`; `2` and `10` produce `10_2`. Do not sort numerically.

### Message path and example

```text
opendoors_chats/{chat_id}/message/{message_id}

{
  senderid: "12",
  senderName: "Example Guest",
  reciverId: "34",
  message: "Is this property available?",
  timestamp: <Firestore Timestamp>,
  isRead: false
}
```

Important exact spellings:

- Collection is `message`, singular.
- Sender field is `senderid`, lowercase `id`.
- Recipient field is `reciverId`, matching the current misspelling.
- Messages are currently text-only with no explicit message-type field.
- `message_id` is the Firestore-generated ID returned by `.add(...)`.
- Timestamps are native Firestore `Timestamp` values, currently generated with `Timestamp.now()` on the client, not server timestamps. `<Firestore Timestamp>` above is a type placeholder, not stored text.
- Room metadata and the message are separate writes. The app currently continues with the message write if room metadata fails. Backend should handle missing/inconsistent room data explicitly, rather than treating client metadata as authoritative.

### Device-token path and example

```text
opendoors_users/{backend_user_id_as_string}

{
  uid: "34",
  name: "example@example.test",
  isOnline: false,
  pro_pic: "example-profile.jpg",
  token: "<redacted FCM device token>"
}
```

`name` currently contains the email passed to `AuthService`, rather than a guaranteed display name. `token` is an FCM registration token, not the app's API bearer token or a OneSignal subscription ID.

Current token lifecycle:

- Profile synchronization fetches an FCM token and merges it into this user document when available. On iOS, it first waits for an APNS token; profile synchronization can finish without a push token if APNS is unavailable.
- There is only **one token field per user**. A later device synchronization can overwrite another device's token.
- Logout attempts to set `token` to `""`. If Firestore logout cleanup fails, local logout still completes, so a stale remote token can remain.
- No `onTokenRefresh` subscription, per-device token records, platform field, registration timestamp or removal timestamp was found in the active source.

Please confirm a token-registration/refresh/removal contract for multi-device support. The app team will need to implement that contract; the existing single-token document is only the current integration baseline.

## 3. Chat push integration contract to return

The backend handoff proposes accepting only chat/message identifiers. Please define the authenticated route and its response/error codes. Example **request shape, not an implemented endpoint**:

```json
{
  "chat_id": "12_34",
  "message_id": "example-message-id"
}
```

Backend responsibilities:

1. Authenticate the API user and verify authorization against the message and conversation. Do not rely on client-supplied sender/recipient claims or unchecked Firestore fields alone.
2. Load the actual message, participants and recipient's token from Firestore; derive notification content server-side. Reject unauthorized or inconsistent records and skip missing/empty/invalid tokens.
3. Deduplicate delivery by chat/message identity so retries do not generate duplicate pushes.
4. Send the notification through server-held credentials and return a defined outcome that the app can handle.

The app currently writes the message but does not retain the `.add(...)` result or call such an endpoint. Once backend provides the contract, app work is needed to retain `message_id` and invoke it after a successful write. A Firestore creation trigger is an alternative server design, but no trigger or endpoint is assumed to exist today.

### Current chat tap payload

The FCM chat tap handler reads these **string data fields**:

```json
{
  "notification": {
    "title": "New message",
    "body": "Is this property available?"
  },
  "data": {
    "id": "12",
    "name": "Example Guest",
    "propic": "example-profile.jpg"
  }
}
```

Here `data.id` is the **other participant/sender's backend user ID**, not a booking ID or chat ID. Backend must derive these values from authorized records; the app must not submit arbitrary tokens, titles or bodies to the notification endpoint.

Current FCM foreground handling expects a notification payload, not only a data-only push. Android uses the existing `high_importance_channel`; iOS requests alert/badge/sound presentation. Configure provider-specific sound/channel settings server-side and test on devices; user permission/mute settings still apply.

Sources: `lib/firebase/chat_service.dart`, `lib/firebase/message.dart`, `lib/firebase/auth_service.dart`, `lib/screen/profile_screen.dart`, `lib/controller/login_controller.dart`, `lib/screen/home_screen.dart`.

## 4. Host-event notifications — separate from chat

The product tickets additionally require pushes for:

- New inquiry on a host's listing.
- Booking on a host's listing.
- Failed booking-payment transaction affecting a host's listing.

These are separate from the chat endpoint described in the original backend handoff. Please confirm server event generation, listing ownership lookup, persisted notification history and deduplication for each event. A failed wallet top-up or subscription payment must not be treated as a failed booking for an unrelated host.

The app also initializes OneSignal and tags users with `user_id` in login/signup flows. This is separate from Firestore FCM tokens. Please confirm which provider and authenticated recipient mapping will deliver each event; avoid sending the same event through both providers unintentionally.

Current notification history endpoint: `POST /user_api/notification.php` with the existing `uid` input. Its model reads `NotificationData` entries containing `id`, `uid`, `datetime`, `title`, `description`, plus `type` (or `notification_type`) and `booking_id` (or `book_id`). For a booking, return explicit `type: "booking"` and `booking_id` instead of requiring title/description parsing. Authorization must still scope history to the signed-in user.

The notification history screen can open booking records. The current **FCM push-tap handler is chat-specific**; host-event push taps need a type-aware payload contract and an app routing update. Do not reuse the chat `data.id` shape for a booking ID. Inquiry/failure destinations and identifiers also need agreement between app and backend.

Please return a canonical enquiry total if enquiry lists are paginated. The current dashboard uses the enquiry-list length and needs all host enquiries or a trusted total.

## 5. Payment integration already present in the app

API host: `https://admin.opendoorsapp.com`. New payment requests use JSON and the signed-in user's API bearer token.

- Package initialization: `POST /paystack/initialize.php`, `{"purpose":"package","resource_id":123}`. No client price/user ID.
- Wallet initialization: same endpoint, `{"purpose":"wallet","amount":"500.00"}`. Amount is an NGN decimal string; the backend converts to kobo.
- Verification: `POST /paystack/verify.php`, `{"reference":"<retained-reference>"}`. Only explicit server-confirmed success completes checkout.
- The app opens `authorization_url`, retains pending references for retry, and refreshes wallet/subscription data after verification. Redirects and client payment IDs are not proof of payment.
- Retired Paystack initialization/direct provider verification and retired wallet/package fulfillment calls are removed from the active flow. Booking Paystack checkout remains disabled pending trusted pricing.

Please define terminal failure/cancellation semantics for pending references so abandoned checkouts can be resolved safely. Confirm repeated successful verification and webhook retries fulfill the same payment exactly once.

## 6. Backend/infrastructure confirmations required

Please confirm, without sharing private keys or tokens in tickets:

- The exposed Firebase service-account key has been revoked, and replacement server credentials are configured securely. App code removal does not establish revocation.
- Server credentials can read the required Firestore collections and send pushes to the correct Firebase project. Confirm APNS/provider configuration for iOS.
- The chat integration contract and the separate host-event notification contracts are deployed and documented.
- Trusted booking quoting/settlement, quota enforcement, referral fulfillment and canonical enquiry counts are implemented or assigned with their remaining dependencies identified.

These infrastructure states cannot be verified from the app repository.

## 7. Test fixtures and acceptance cases

No live test user, active package ID, test property, conversation/message IDs, recipient device or test-mode credentials have been supplied. The IDs in this packet are examples only. Arrange fixtures through the team's secure channel.

Required fixtures:

| Area | Fixture |
| --- | --- |
| Package payment | Authenticated test user and a real active test package ID/price; confirm Paystack test mode. |
| Wallet | Agreed test top-up, e.g. NGN500.00, and a known starting balance. NGN500.00 is a proposed test value, not an executed transaction. |
| Booking | Real test property with a known nightly price, available check-in/out dates, and an expected server quote/settlement matching the agreed rules. |
| Chat | Two test backend user IDs, actual room/message IDs, recipient signed in on a physical device with notification permission, and server access to their sanitized test documents. |
| Host events | Test host/listing and controlled inquiry, booking and failed-booking-payment events. |

Acceptance checks:

- Successful package/wallet verification fulfills exactly once; cancellation, pending/failed payment, verification retries and webhook replays cannot create duplicate credit or activation.
- Booking 24–25 charges one night with zero tax. On NGN50,000 accommodation without discounts/fees/wallet, guest total is NGN50,000 and host accommodation earnings are NGN45,000 after NGN5,000 commission.
- Message push reaches only the intended participant and opens the correct conversation. Unauthorized/missing message IDs and empty/stale tokens are handled safely; retries do not duplicate delivery.
- Host inquiry/booking/failure events reach the listing owner, persist in notification history, update relevant counts, and open the agreed destination.
- Test app-open, background and terminated states, sound permission/mute behavior, token refresh, logout and multi-device behavior on real iOS/Android devices.
- Free host can own three non-deleted listings across active/inactive/unpublished statuses; the fourth is rejected server-side. Deleting one frees exactly one slot, including under concurrent requests.

Local app verification to date: 45 Flutter tests passed, including the new home-image contract tests. An earlier iOS build was verified rendering onboarding on the iPhone 17 Pro Max simulator; the new admin image has not been verified end to end against the server. These checks do not establish production payment fulfillment, push delivery or credential revocation.

## 8. Admin-controlled home search background

The home search hero (“Find a place that feels like home”) now reads an optional `HomeData.home_hero_image` string from `POST /user_api/u_home_data.php`. This is a newly supported app contract; the current live response could not be verified because guest home/settings requests returned HTTP 403 during this change. No existing admin banner field was identified in the app model, and no backend/admin source is present in this checkout.

Backend/admin work required:

- Add or connect an admin control to upload, replace and remove the home search background image, and persist the selected published image.
- Include `home_hero_image` alongside the existing `HomeData` fields for guest and authenticated home requests. Return either an absolute public HTTPS image URL or a media path relative to `https://admin.opendoorsapp.com/`.
- Return `null` or an empty string when no background is configured. The app displays a neutral background and keeps the search form usable; it does not substitute a bundled photo or a listing image.
- Return a new URL when replacing an image, using a new filename or version query parameter, so image caches do not retain the old photo. Keep signed CDN URLs intact and make the image readable by the app.

Example field in the existing response envelope:

```json
{
  "Result": "true",
  "HomeData": {
    "home_hero_image": "images/home/hero-20261206-01.webp"
  }
}
```

The response above illustrates the new field; retain all existing home response fields. The app refreshes home data on home entry and pull-to-refresh, and the refresh indicator now awaits the API requests. This is not real-time image pushing while the user remains on the same screen.

Acceptance: an admin publishes image A; guest and signed-in users see A. Admin replaces it with a newly versioned image B; refreshing home shows B without a new app release. Removing the image or an image-load failure shows the neutral background while search remains usable. Admin upload/publishing and end-to-end validation remain backend work; this frontend change does not implement the portal itself.

Frontend validation for this contract: all 45 Flutter tests passed; targeted analysis reported zero errors and only the existing `WillPopScope` deprecation notices.
