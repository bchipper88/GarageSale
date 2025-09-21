# GarageSale iOS App

GarageSale is a SwiftUI iPhone app that helps shoppers quickly gauge the value of items they find at garage sales. Snap a photo, optionally add a short description, and the app looks up comparable active and recently sold listings. The project ships with mocked data, but you can flip a flag to call OpenAI’s `responses` endpoint (with web search + structured output) for live research.

## Features
- Camera-driven capture flow tailored for on-the-go item scans.
- Async valuation lookup service (mocked by default) with a turnkey OpenAI integration point.
- Unified list of comparable active and sold listings, including pricing, source, and deeplinks.
- Persistent history tab that stores every search (saved in `UserDefaults`).
- SwiftUI-first UI with previews for rapid iteration.

## Project Structure
```
GarageSale/
├─ GarageSale.xcodeproj      // Xcode project
├─ GarageSale/
│  ├─ App/                   // App entry point
│  ├─ Models/                // Codable domain models
│  ├─ Services/              // Valuation service & configuration
│  ├─ Stores/                // History persistence
│  ├─ Components/            // Reusable view bridges (camera picker)
│  ├─ Features/
│  │  ├─ Search/             // Capture & valuation UI + view model
│  │  └─ History/            // Past searches UI
│  ├─ Assets.xcassets        // App icon & Accent color placeholder
│  └─ Preview Content/       // SwiftUI previews assets
└─ README.md
```

## Getting Started
1. Open `GarageSale/GarageSale.xcodeproj` in Xcode 15 or newer.
2. Select the `GarageSale` target and your preferred iOS simulator or device.
3. Update the bundle identifier and signing team if you plan to deploy to a device.
4. Build & run. Mock listing data will appear after taking a picture unless an OpenAI key is configured.

> **Note:** Without an API key the app falls back to deterministic mock data so you can explore the UX safely.

## Using OpenAI For Live Valuations
`ValuationService` can call OpenAI’s `POST /v1/responses` endpoint. The request attaches your captured image, optional context, and instructs the assistant to perform a `web_search` tool call before returning structured JSON that maps directly into the app. If you configure a Supabase backend (see below) the iOS client talks to that endpoint instead and keeps the OpenAI key on the server side.

### Configure locally
1. Create an `.env` file or update your Xcode scheme’s *Environment Variables* with `OPENAI_API_KEY=sk-...` (never commit secrets).
2. Optionally set `OPENAI_MODEL` (defaults to `gpt-4.1-mini`), `OPENAI_ORGANIZATION`, or `OPENAI_PROJECT` if you segment usage.
3. Build & run. When a key is present `GarageSaleApp` injects a live `ValuationService` that uploads the captured JPEG, asks the assistant to pull comparable listings, and renders the structured response.

The JSON schema the assistant must honour is embedded in `ValuationService`. It expects an array of `results` with:
- `title` *(required)* – short listing title
- `subtitle` *(optional)* – extra context/condition
- `price` *(optional number)* – numeric amount
- `currencyCode` *(optional)* – ISO 4217 code
- `listingURL` *(optional)* – direct deeplink
- `thumbnailURL` *(optional)* – preview image URL
- `listingType` *(required)* – `active` or `sold`
- `source` *(required)* – marketplace name
- `soldDate` *(optional)* – ISO8601 string when completed

If the assistant cannot find trustworthy data it should return an empty array (the UI handles that case gracefully).

### Production hardening tips
- **Protect the key:** Call OpenAI from your own backend in production so the API key never ships in the binary.
- **Cache important lookups:** Persist results server-side to avoid repeated searches for the same SKU.
- **Augment web search:** Combine OpenAI’s synthesis with first-party marketplace APIs (eBay Browse/Buy) to validate pricing and fetch authoritative thumbnails.
- **Observe costs:** The `max_output_tokens` is capped at 1000; tune model choice (`gpt-4.1-mini` vs `gpt-4o-mini`) to balance cost/latency.

## Using the Supabase Backend
Set these environment variables in your Xcode scheme (or CI) to point the app at your Supabase deployment:

| Variable | Example | Notes |
| --- | --- | --- |
| `GARAGESALE_SUPABASE_URL` | `https://ayltvxqkiuoloqvuttfi.supabase.co` | **Required.** Base URL to your Supabase project. |
| `GARAGESALE_SUPABASE_VALUATION_PATH` | `functions/v1/valuations` | Optional. Defaults to the same path. |
| `GARAGESALE_SUPABASE_HISTORY_PATH` | `functions/v1/history/%@` | Optional. `%@` is replaced with the user id. |
| `GARAGESALE_SUPABASE_ANON_KEY` | `eyJh...` | Optional. Added to the `Authorization` (Bearer) & `apikey` headers when hitting the function. |

The Supabase Edge Function `functions/v1/valuations` should accept a multipart form upload (`photo`, `userId`, optional `description`), forward the image/context to OpenAI (or any other AI/marketplace logic you host server-side), and return the familiar `ValuationResult` array. Implement another function/route (`functions/v1/history/:userId`) to return the user’s saved valuations if you plan to sync history from the backend.

## Working With Your Own Backend
If you prefer a different platform, point `SupabaseService` at your API (or implement another service) and return JSON that mirrors `ValuationResult` so the UI remains unchanged. Remember to keep credentials server-side and authenticate requests from the app.

## Data Persistence & Privacy
- History is stored locally via `UserDefaults` (no cloud sync yet). Each record includes a JPEG thumbnail (compressed) and valuation metadata.
- Consider migrating to Core Data or CloudKit if you need richer analytics, multi-device sync, or large history sets.

## Extending the App
1. **Authentication:** Gate history behind a profile, sync with iCloud.
2. **Filters & Sorting:** Allow users to filter by sold vs. active, price ranges, or marketplaces.
3. **Offline Support:** Cache prior valuations and show last-known pricing when offline.
4. **Notifications:** Notify users when tracked items drop below a target price (requires backend polling).
5. **Share Sheet:** Export valuations as PDFs or shareable links.

## Testing
- SwiftUI previews cover the primary screens with sample data.
- Add UI tests (XCTest / XCUITest) to automate camera permissions, capture flow, and history interactions once the backend is wired up.

## Requirements
- Xcode 15+
- iOS 16.0+ deployment target (camera access requires physical device).
