# Ticket audit and backend handoff

Reviewed 6 December 2026 against the Flutter source and the supplied `payment-and-notifications-app-handoff.md`. The supplied document is technical context, not a separate request to access production, revoke credentials, send messages, or make charges. No live payment or admin operation was performed.

“Implemented” below means present in source; it does not claim device acceptance testing or production backend validation. Blank ticket rows were omitted and duplicate requests combined.

For a focused packet to send backend, see [Backend integration handoff](backend-integration-handoff.md). It includes the exact wire keys, token lifecycle, chat tap payload and host-notification routing gaps.

## Ticket status

| Ticket | Before this change | Result / remaining work |
| --- | --- | --- |
| Listing address autocomplete / geolocation | Lagos suggestions and map pin picker existed | Removed duplicate City/Country input; fixed address choices use the supplied list. Choosing an area opens the geocoded map to confirm the actual property pin. Device geocoding/maps QA required. |
| Multiple listing pictures | Already implemented | Multi-image picker and additional-photo upload exist. Upload retries now retain progress. Confirm gallery API behavior with backend. |
| Refresh after host approval | Approval fetched on entry | Added foreground polling every 30 seconds while pending and refresh on app resume; approval transition refreshes home and host dashboard. Requires backend to return approved status and host permissions consistently. |
| Remove City/Country | Duplicate input remained | Removed; existing backend payload still receives the selected address in `ccount`. Country selector remains per later ticket. |
| Failed publication becomes draft | Form lost on re-entry | Added per-user local draft saved before publication, restored on add-property entry, removed after successful media completion. Keeps photos and returned property ID for upload retries. This is a device-local recovery draft, not a server-side draft listing. |
| Guests view reels / nearby | Already allowed | Bottom navigation permits guest access to both; read endpoints and device location permissions still need live QA. |
| Home background photo and bottom search / small form | Already implemented | Search at the bottom of the hero opens the location, rooms, amenities and house-type form. The bundled background photo has been removed; the app now reads optional `HomeData.home_hero_image` and uses a neutral fallback. Admin upload/publishing and live API validation remain backend work; see section 8 of the backend handoff. |
| Subscription new UI | Existing plan UI present | **Complete — confirmed by the user.** No further design reference needed. |
| Country displays Nigeria instead of +234 | Already implemented | Country dropdown translates 234/+234 display to Nigeria. |
| Listing/search fixed Lagos locations | Shared list already implemented | All parent and child options from the request are present. Listing field now validates against those options. Search sends the selected area's first component as keyword so parent searches can match child addresses; backend must support contains/hierarchy matching. |
| Search form resets | Reset on open only | Clears editable location and filters after search completes, retaining active result filters separately. |
| Search house type | Already implemented | Existing house-type options and filtering retained. |
| KYC photo/account details prompt | Already implemented | Shared guard requires name/email/phone/profile photo and approved KYC before adding a property. Bank-account requirements are not specified by this ticket or API contract. |
| Enquiry count | Dashboard report could be stale | Dashboard now reads the enquiry list and uses its length for the enquiry tile. Falls back to dashboard value if list fetch fails. Backend needs a total field if it paginates this list. |
| 10% commission on all bookings | Tiered rate helpers (2.5%, 1%, 0.5%) | Product confirmed: deduct 10% from the host’s accommodation earnings only; exclude other fees and do not add it to the guest bill. Client helpers use 10%. **Backend settlement remains pending**; coupon interaction and rounding are not yet confirmed. |
| Host notifications + sound: inquiry, booking, failed payment | Notification receiving infrastructure existed | Android foreground sound/high priority explicitly enabled; iOS presentation sound already enabled. **Server event generation/delivery and device QA pending.** Client cannot guarantee delivery or override user mute/OS settings. |
| Free host limited to 3 listings | Entry directed free hosts toward subscription | Free hosts can open the dashboard; shared create guard refreshes plan/listings, permits up to 3, and prompts subscription at the limit. Product confirmed that unpublished/inactive listings count and deletion frees a slot; the client counts every returned listing without filtering status. Recovery of an owned partially uploaded listing is allowed. **Server quota enforcement pending** to handle concurrent requests and bypasses. |
| Referral copy | Different dynamic reward text | Product confirmed the current sheet amounts: NGN3500 combined benefit, N1500 for referrer on joining, N2000 off friend's first booking. Frontend copy already matches. Actual reward/coupon fulfillment requires backend confirmation. |
| Referral button | Could share before package/referral data loaded; no iPad anchor | Loads code, handles missing code, awaits app metadata, supplies share origin, shares code + store link. A true referral deep-link/install attribution contract is still needed. |
| FAQs label and matching answer margins | “Helps & FAQs”; different horizontal padding | Changed visible heading to FAQs and answer padding to match questions. |
| Notifications plural | Singular menu/page | Changed both to Notifications. |
| Fixed profile email and phone | Email editable; phone already display-only | Email read-only; phone remains display-only. Server should reject identity changes outside verified account-change flows. |

## Payment integration implemented from the supplied contract

- Wallet: authenticated `POST /paystack/initialize.php` with `{purpose: "wallet", amount: "500.00"}` in naira; validates positive amounts and at most two decimal places.
- Package: same endpoint with `{purpose: "package", resource_id: 123}`. No client amount or user ID is sent.
- Checkout opens the returned HTTPS authorization URL. Redirects only trigger verification; they never establish payment success.
- Verification: authenticated `POST /paystack/verify.php` with the retained reference. Only `success: true` and `status: "success"` complete checkout.
- Pending reference is persisted per user and purpose and can be retried by reopening checkout, including after restart. A pending reference currently takes priority over starting another payment; backend terminal-failure/cancellation semantics are needed to safely resolve abandoned checkouts.
- Safe backend `message` is displayed for non-2xx errors. Wallet/home or subscription/dashboard data refresh after verified success. Retired wallet/package fulfillment methods no longer call the server.
- Removed legacy Paystack initialization/direct provider verification and client-secret handling from the active flow. Alternate wallet/package gateways are blocked before charging because the provided fulfillment contract supports Paystack only.
- Paystack booking checkout displays temporary unavailability; it does not initialize a charge or mark a booking paid. The handoff says trusted booking pricing is unavailable.
- Existing non-Paystack booking integrations are outside the supplied new contract and still require backend payment-authority review before release.

## Backend work / decisions still needed

### Booking quote and 10% commission — product feedback incorporated

Confirmed by product through the user:

- Price is per night. Check-in on the 24th and checkout on the 25th is **one night**; checkout day is not charged. Calendar arithmetic must work across month/year boundaries.
- Deduct **10% from host accommodation earnings only**. Do not add a commission surcharge to the guest bill or take commission on caution/party fees.
- **Exclude tax for now.** New booking estimates and payloads use zero tax; the tax row has been removed from the new-booking review. Existing historical booking receipts remain server records.
- The free plan allows three listing records. Unpublished/inactive records count; deleting a record frees a slot. The host listing endpoint must include all non-deleted statuses for the client check; the server must enforce the same rule atomically.
- Referral amounts in the current OpenDoors User sheet are confirmed: NGN1500 for the referrer when the friend joins, NGN2000 off the friend's first booking, NGN3500 combined benefit. Source: [OpenDoors User, row 48](https://docs.google.com/spreadsheets/d/1k_sBjp9Hu8UFhKJD4g4-zH9tRC-gAW4p_rrcS_JIU1E/edit?gid=327900788#gid=327900788&range=D48).

Example with no coupon, wallet contribution or additional fees: check-in 24 December 2026, checkout 25 December 2026, nightly accommodation NGN50,000. One billable night gives accommodation NGN50,000, tax NGN0, guest total NGN50,000, host commission deduction NGN5,000 and host accommodation earnings NGN45,000. This illustrates the confirmed rules; it is not a quote for a real property or proof of server implementation.

Frontend changes now count checkout-exclusive nights, reject an incomplete/zero-night stay, and clear old dates and price-driving night counts when the selection resets. The API's legacy `total_day` wire field (Dart argument `totalDays`) now carries the **number of nights**, without renaming the existing contract key.

Still awaiting product rules:

- Whether caution and party fees are collected, their applicability and refund rules. “Exclude tax” did not answer these fee questions.
- Whether partial wallet payment is allowed and when wallet balances are debited/refunded. The earlier wallet question was not answered.
- Coupon eligibility/order and whether host commission is calculated before or after an accommodation discount.
- Currency rounding, supported bounds and any separate same-day/day-use product. The current overnight flow requires checkout after check-in and does not allow a zero-price same-day booking.

Backend must compute trusted quotes from nightly property price and checkout-exclusive dates, set tax to zero, and settle the 10% host accommodation deduction. It must not trust client-submitted `total`, `subtotal`, `total_day`, coupon, wallet, price or tax values. Supply a trusted quote/booking resource, enforce availability and wallet atomicity, and fulfill only from verified provider events.

**Booking Paystack checkout remains unavailable** until the backend implements and validates this contract. The supplied handoff still reports `BOOKING_PRICING_UNAVAILABLE`; no frontend success state or new booking endpoint has been invented.

### Firestore schema available from this repository

The backend handoff requests these details; source provides the following sanitized shapes:

```text
opendoors_chats/{chat_id}
chat_id = the two backend user IDs as strings, lexicographically sorted,
          joined with "_" (example: "12_34")
{
  participants: ["12", "34"],
  lastMessage: "Is this property available?",
  lastMessageSenderId: "12",
  lastTimestamp: Firestore Timestamp
}

opendoors_chats/{chat_id}/message/{message_id}
{
  senderid: "12",                 // actual field spelling/case
  senderName: "Example Guest",
  reciverId: "34",                // actual misspelling in current schema
  message: "Is this property available?",
  timestamp: Firestore Timestamp,
  isRead: false
}

opendoors_users/{backend_user_id_as_string}
{
  uid: "34",
  name: "example@example.test",    // current AuthService stores email as name
  isOnline: false,
  pro_pic: "example-profile.jpg",
  token: "<redacted FCM device token>"
}
```

Sources: `lib/firebase/chat_service.dart`, `message.dart`, `auth_service.dart`. Messages currently contain text, without an explicit message-type field. Room/message timestamps use `Timestamp.now()` on the client. Backend user ID is directly used as Firestore document ID; do not assume this is the Firebase Authentication UID without checking auth/security rules.

The user document currently stores one FCM token. Logout attempts to clear that token, but local logout still completes if the remote write fails. No active token-refresh listener was found. Platform, per-device token records, refresh/removal timestamps and multi-device lifecycle are not defined. Confirm replacement server credentials, Firestore read access and security rules. No server chat-notification endpoint is defined; none was invented. A future endpoint should accept only chat/message IDs and load participants, content and tokens server-side.

The repository source contains no service-account private key in the reviewed active chat flow. Revocation of previously exposed credentials cannot be verified from source. The owner must confirm revocation and replacement in Google Cloud.

### Event notifications and remaining integration contracts

- Server must emit inquiry-created, booking-created/confirmed, and payment-failed events to the owning host, deduplicate them, persist notification history, and send FCM/OneSignal payloads with sound/channel settings.
- Identify notification type and trusted listing/booking IDs so the app can open the corresponding record. Device token validity/refresh handling must be implemented.
- Return a canonical enquiry count, plan entitlement and listing allowance. Enforce 3-listing free limit at create time; client checks are UX only.
- Implement NGN1500 referral credit on eligible joining and NGN2000 first-booking discount according to the requested copy. Define attribution URL, eligibility, anti-duplicate rules and transaction history.
- Server-side listing drafts and create/media idempotency are needed for cross-device recovery. Local drafts retain photos as base64 but reel files remain temporary: user is asked to reselect a missing reel. If property creation times out before returning its ID, the app cannot determine whether a listing was created; reconcile with listing history before retrying. Likewise a media timeout can be ambiguous without idempotent uploads.
- Subscription UI design is complete, as confirmed by the user. No design clarification is outstanding.
- Supply test-mode user/package, wallet amount, sample booking/property/dates and expected quote, test conversation, and recipient device. Do not put credentials or full tokens in this report.

## Validation

Admin-controlled home background update: all **45 tests passed**; targeted analysis reported **zero errors**, with existing `WillPopScope` deprecation notices. Live admin/API verification is pending because the guest endpoint checks returned HTTP 403.

Product-feedback verification: all **38 tests passed**, including checkout-exclusive nights, month/year boundaries, leap day, incomplete stays, and controller date resets. Targeted analysis reported **zero errors**, with two existing SDK deprecation notices and one existing unused-method warning. The changed files passed `git diff --check`. No iOS dependency or native build configuration changed in this feedback pass.

Payment tests exercise the supplied API payloads, authenticated requests, NGN units, invalid amounts, blocked booking initialization, pending rejection, non-2xx error messages, verified success and malformed responses. No production charges were made. The original audit suite passed 30 tests; the product-feedback suite above supersedes that count. Existing warnings and SDK deprecation notices remain. Physical-device QA remains required for map/geocoding permissions, guest feeds, approval polling, multi-photo retries/draft recovery, iPad sharing, checkout redirects and notification sounds.
