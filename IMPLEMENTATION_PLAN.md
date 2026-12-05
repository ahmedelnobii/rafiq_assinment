# Rafiq (Auth & Real-Time Chat) — Final Production Plan

- **Phase 0 Status:** Done (`elnoby@gmail.com`, `user_id: "111"`, phone `777987654`).
- **Architecture:** Strict MVVM + Repository Pattern (`dartz` `Either<Failure, T>`) + Feature-First (ZERO `try/catch` in ViewModels/Cubits).
- **Primary Color:** Green (`#16A34A` Emerald palette, Arabic RTL-first).
- **Stack:** `flutter_bloc` (Cubit) · `equatable` · `dartz` · `dio` · `dart_pusher_channels` (Laravel Reverb) · `get_it` + `injectable` · `flutter_secure_storage` · `go_router` · `flutter_screenutil`.

## Real-Time Chat Highlights
- **Messages via Dio + Live Reverb Overlay:** Initial/refreshed messages via `GET /home/chats/messages`, sending via `POST /home/chats/send` (multipart `<= 5MB`), live incoming events via `dart_pusher_channels` (`private-inbox.*` + `private-chat.*`).
- **Connection Statuses:** `connecting`, `connected`, `reconnecting` (exponential backoff), `disconnected`/`error` with manual Retry button.
- **Auto-Reconnect & Gap Sync:** Automatic resubscribe to all private channels + automatic Dio message re-fetch on reconnect + `AppLifecycleState.resumed` health check.
- **Message Delivery Statuses:** Optimistic `sending` -> `sent` (deduplicated by `id`) -> `failed` with one-tap retry.

## Execution Roadmap
- [x] **Phase 0 — Live Endpoint Probing**
- [ ] **Phase 1 — Core, DI, `Failure`/`dartz`, `PusherRealtimeService`, Green Theme & `GoRouter`**
- [ ] **Phase 2 — Auth Feature (`Either<Failure, T>`)**
- [ ] **Phase 3 — Real-Time Provider Chat Feature (Core Focus)**
- [ ] **Phase 4 — AI Assistant & Home Shell**
- [ ] **Phase 5 — Verification (`build_runner`, `flutter analyze`, `flutter test`)**
