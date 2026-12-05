# HamroSpace mobile (Flutter)

Setup (the repo holds `lib/` + `pubspec.yaml` only):

    flutter create --org com.hamrospace --project-name hamrospace --platforms android .
    flutter pub get
    flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api

Android: in `android/app/src/main/AndroidManifest.xml` add
`<uses-permission android:name="android.permission.INTERNET"/>` and, for the http dev server,
`android:usesCleartextTraffic="true"` on `<application>`.
`flutter_secure_storage` needs `minSdkVersion 23` (android/app/build.gradle).
Physical phone: use your PC's LAN IP instead of 10.0.2.2.

Layout: lib/core (network, theme, widgets, utils) and lib/features/<feature>/{domain,data,presentation}.

## Maps and location (added)
Packages: flutter_map + latlong2 (free official OpenStreetMap tiles in light mode, free CARTO Dark Matter
tiles in dark mode), geolocator, url_launcher. Run `flutter pub get`.

AndroidManifest.xml (inside <manifest>):

    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <queries>
      <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="geo"/></intent>
      <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
    </queries>

Tiles: the free public OSM tile server is fine for development and light use. For a production launch with heavy
traffic, switch the URLs in `lib/core/widgets/app_map.dart` to a paid plan (MapTiler, Stadia, Thunderforest...).
Always keep the attribution.

## Branding (icon, splash, app name)
After `flutter create --platforms android .`, run once from the project root:

    sh tools/apply_branding.sh
    flutter clean && flutter run

It copies the ready-made Android resources in `android_branding/res/` (your icon, adaptive icon, round icon,
crimson launch screen with the logo, Android 12 splash) into `android/`, and sets the app name to "HamroSpace".
Uninstall the old app from the phone first so the new icon shows.
(`flutter_launcher_icons` / `flutter_native_splash` config is also in pubspec.yaml for iOS; optional.)

## Search, map and profile (added)
- Tabs: Home, Search (keyword list or map, shared filters), Saved, Host, Profile.
- Map search: drag the map, tap "Search this area", pick a radius (1 to 25 km). Pins are price bubbles.
  The listing summary API has no coordinates, so pins are positioned by fetching each result's detail (cached).
  Ask your backend to add `latitude` and `longitude` to the listing summary and this becomes a single request.
- Notifications = booking updates (accepted, cancelled, completed) shown on Profile, with a badge. No push yet.
- Run `flutter pub get` (new package: image_picker for profile photos).

## Map picker, privacy, checkout (latest)
- Search > Map: drag the map under the pin (it lifts while dragging and drops with a bounce), the address updates,
  then "Confirm Location". Results show as price pins plus a draggable list; change the radius or filters any time.
- Listings show only the area. The exact address and map unlock on the booking page once the host accepts.
  (Client-side only: have the backend withhold exact coordinates until a booking is confirmed.)
- Reserve > review request > payment method (UI only, nothing is charged) > confirmation.
- Mock mode: a pending booking is auto-accepted after 15 seconds so you can see the notification and unlocked address.
- Map tiles: CARTO Voyager / Dark Matter (Google-like, free, no key) with OSM fallback.

## Configuration (env.json)
Copy `env.example.json` to `env.json` (git-ignored) and fill it in:

    { "API_BASE_URL": "http://10.0.2.2:8080/api", "USE_MOCK_API": true, "MAP_API_KEY": "your_carto_key" }

Run with: `flutter run --dart-define-from-file=env.json`
(VS Code: use the "HamroSpace (env.json)" launch config. Android Studio: Run > Edit Configurations >
Additional run args.) Values are baked in at build time, so stop and re-run after editing env.json.
Get a free CARTO key at https://carto.com/basemaps/apikey. Do not add website restrictions to the key
(mobile apps send no website and would get 403s). Without a key the map falls back to plain OSM tiles.

## Map quality and style
- Sharp tiles: high-density phones get CARTO @2x tiles automatically (needs MAP_API_KEY).
- MAP_STYLE in env.json: "auto" (follows the app theme), "light" or "dark".
- After "Confirm Location" the results open as a list (nearest first). Tap "Map" for pins, "List" to come back.

## Latest changes
- New booking flow (newest API): request -> host accepts/declines -> guest pays the booking fee with Khalti
  (`POST /bookings/{id}/payments/initiate`, then `POST /payments/{id}/verify`) -> exact address + host contact unlock.
- Host screens: Profile > Booking requests (`GET /bookings/requests`) with accept, decline, check-in, no-show, complete.
- Photos: listing photos, profile photo and review photos (max 3) use presigned uploads.
- Listings have an `area` label (what guests see instead of the street).
- Email OTP after sign-up (verify now or later), Home with services, Search with place search, step-by-step Add listing.
- Mock mode: OTP is 123456; a request is auto-accepted after 15 s; the payment page is a demo dialog.
