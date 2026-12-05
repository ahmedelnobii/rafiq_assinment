# Rafiq — Logical Code Review

> **Static analysis:** `flutter analyze` → **No issues found** (0 errors, 0 warnings).
> The analyzer only catches syntax and type problems. The issues below are **logical and behavioral bugs** found by reading through the code manually.

| Severity | Count |
| :--- | :---: |
| 🔴 Critical | 3 |
| 🟠 High | 4 |
| 🟡 Medium | 6 |
| 🔵 Low / UX | 6 |

---

## 🔴 Critical

### C1. Infinite token-rotation loop when private-channel auth fails
**File:** `lib/core/realtime/pusher_realtime_service.dart` → `_subscribeSingleChannel` → `onAuthFailed`

**Problem:** On **any** `/broadcasting/auth` failure, including a `403` because the user doesn't have access to that channel (not because the token expired), the code calls `refreshTokenSafely()` and then resubscribes. The resubscribe fails again, `onAuthFailed` fires again, and the token gets refreshed again. The loop never ends and burns a new Sanctum token on every iteration.

**Fix:** Only refresh when the status code is `401`, and allow **one** recovery attempt per channel (track attempts in a `Set<String>`).

---

### C2. The new token never actually reaches the channels after a refresh
**File:** `pusher_realtime_service.dart` → `_resubscribeAllDesiredChannels` / `_subscribeSingleChannel`

**Problem:** `client.privateChannel(name, authorizationDelegate: ...)` is called without `forceCreateNewInstance: true`. The package returns the **cached channel instance with its old delegate**, whose headers still hold the old token. So:
- resubscribing after `onTokenRefreshed` has no effect
- C1 becomes guaranteed: the retry authenticates with the same revoked token

**Fix:** Make the delegate read the token dynamically at request time (a custom `EndpointAuthorizableChannelAuthorizationDelegate` that calls `_storage.getToken()`), **or** unsubscribe and recreate the channel with `forceCreateNewInstance: true`.

---

### C3. Cascading token refreshes for concurrent requests
**File:** `lib/core/network/interceptors/auth_interceptor.dart` → `onError`

**Problem:** The `Completer` lock only covers requests whose `401` arrives **while a refresh is in progress**. A request that left with the old token and gets its `401` **after** the refresh finished (`_refreshCompleter = null`) starts a **new** refresh. Because Sanctum revokes the old token on refresh, every request in flight rotates the token again, and requests can start failing.

**Fix:** Before refreshing, compare the token the request was sent with (`options.headers['Authorization']`) to the stored token. If they differ, someone already refreshed, so retry directly with the stored token and skip the refresh.

---

## 🟠 High

### H1. Error SnackBars reappear on unrelated actions (missing `listenWhen`)
**Files:** `login_view.dart`, `register_view.dart`, `inbox_view.dart`, `ai_chat_view.dart`, `profile_view.dart`

**Problem:** This is the same pattern as the OTP bug we fixed. `copyWith` keeps `errorMessage` and `status`, and the `listener` has no `listenWhen`, so any later emit re-runs the listener:
- **Login:** after a failed login, tapping the password eye icon shows the error SnackBar again.
- **Inbox:** `connectionState` emits every few seconds while reconnecting, so any stored `errorMessage` (for example a failed `openChat`) gets shown **over and over**.

**Fix:** Add `listenWhen: (p, c) => p.status != c.status || p.errorMessage != c.errorMessage` and clear the message after showing it.

---

### H2. Going back to Register and tapping the eye or gender re-opens the OTP screen
**File:** `register_view.dart`

**Problem:** After a successful registration the status stays `otpSent`. If the user goes back to the register screen and taps the eye icon or a gender chip, the state is emitted again with `otpSent`, so the listener **pushes the OTP screen again** and shows the SnackBar again.

**Fix:** `listenWhen: (p, c) => p.status != c.status`, and/or reset the status to `initial` after navigating.

---

### H3. The OTP timer keeps running after a successful verify
**File:** `otp_cubit.dart`

**Problem:** After `verified`, the `Timer.periodic` is not cancelled. On the next tick `infoMessage` changes from a value to `null`, which satisfies `listenWhen`, so the `verified` branch runs again. That means `setAuthenticated` or `pushReplacement` gets called a second time. This doesn't show up today only because the screen is disposed in under a second, which makes the behavior fragile.

**Fix:** Call `_timer?.cancel()` as soon as the status is `verified`.

---

### H4. Missing iOS permissions for image picking
**File:** `ios/Runner/Info.plist`

**Problem:** `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription` are not present. On iOS, the app **crashes** when the user tries to attach an image in a chat.

**Fix:** Add both keys with Arabic description strings.

---

## 🟡 Medium

### M1. Retry errors after a refresh are swallowed and shown as `401`
**File:** `auth_interceptor.dart`

If the request succeeds on token refresh but the **retry** fails for another reason (`422`, `500`, timeout), the `catch (_)` falls through to `handler.next(err)` with the **original `401`**. The user sees "session expired" instead of the real error.
**Fix:** `on DioException catch (e) { return handler.reject(e); }`.

### M2. `/auth/refresh-token` likely won't work with an expired token
Sanctum validates the bearer token on the refresh route itself. If the token has actually **expired** (not just been revoked), the refresh call returns `401` and automatic refresh never succeeds. Automatic refresh is only useful if the backend allows refreshing an expired token. **This needs confirming with the backend.**

### M3. Repeated inbox reloads while a filter is active
**File:** `inbox_cubit.dart` → `_handleRealtimeEvent`

When a channel filter (for example `طبي`) is on and an `inbox.updated` event arrives for a thread in another channel, that thread isn't in the list, so `loadChats(silent: true)` is called. The thread still won't show because of the filter, and **every event** triggers another API call.
**Fix:** Ignore events that don't match `selectedChannel`, and only update the channel badge.

### M4. Events on the chat channel are not verified
**File:** `chat_room_cubit.dart`

We subscribe to `private-chat.{channel}.{id}`, but we have only ever captured events on the `inbox` channel (`inbox.updated`). If the chat channel uses a different payload shape (for example `{ "message": {...} }`), `fromJson` produces an empty `id` and the event is silently dropped. Real-time updates currently depend on the inbox channel.

### M5. `user_$userId` fallback is an unverified assumption
**File:** `ai_chat_repository_impl.dart`

The `session_id = user_{id}` fallback is based on the Postman description only. If the backend uses a different format, it will return an error or an empty history. **Needs confirming with the backend.**

### M6. The session-expired message is never shown
`AuthSessionCubit` emits `errorMessage: 'انتهت صلاحية الجلسة...'`, but `LoginView` doesn't listen to `AuthSessionCubit`. The user is sent to the login screen without any explanation.

---

## 🔵 Low / UX

| # | Issue | File |
| :--- | :--- | :--- |
| L1 | The support chat shows the user's own name (the backend returns `name = user.full_name`) | `chat_thread_tile.dart`, `chat_room_view.dart` |
| L2 | A red "not connected" banner flashes on app start because the initial state is `disconnected` before `connect()` is called | `realtime_connection_status.dart` |
| L3 | A failed AI message stays in the list with no failed indicator and no retry | `ai_chat_cubit.dart` |
| L4 | `_scrollToBottom` scrolls the user down when a new message arrives even if they scrolled up to read older messages | `chat_room_view.dart` |
| L5 | `state.extra!` crashes on a deep link or web refresh (`/otp`, `/chat-room`, `/reset-password`) | `app_router.dart` |
| L6 | `failed` messages are appended at the end after `loadMessages`, so they appear below newer messages | `chat_room_cubit.dart` |

---

## Suggested fix order

1. **C1 + C2 together** (realtime auth delegate): they're linked, and C1 burns tokens.
2. **C3 + M1** (interceptor).
3. **H1 + H2 + H3** (`listenWhen` across screens).
4. **H4** (iOS permissions, a one-line fix).
5. Confirm **M2 + M5** with the backend.
6. The rest as time allows.
