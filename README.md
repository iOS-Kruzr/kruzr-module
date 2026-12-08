# Kruzr360 iOS SDK

Kruzr360 helps your iOS app detect and record driving trips and display routes and driving insights. It also provides vehicle management, leaderboards, rewards, and First Notice of Loss (FNOL) APIs.

The Swift package and import are named **`KruzrModule`**. The main entry point is [`Kruzr360.sharedInstance`](KruzrModule/Kruzr360.swift).

[Install](#install) · [Quick start](#quick-start) · [Trips and sync](#trips-and-sync) · [Driving insights](#driving-insights) · [FNOL](#first-notice-of-loss-fnol) · [Enum reference](#enum-reference)

## Install

**Requirements** • iOS 18.6 or later and Xcode 16 or later. The package uses Swift tools 6.0 and compiles in Swift 5 language mode.

1. In Xcode, open **File → Add Package Dependencies**.
2. Enter the source repository URL and choose the version supplied by Kruzr. For a local checkout, choose **Add Local** and select the folder containing [`Package.swift`](Package.swift). If Kruzr supplied a binary Swift package, add that package instead.
3. Add the **KruzrModule** product to your app target and use `import KruzrModule`.

Configure permissions in the **host app target** before calling setup or starting trip monitoring.

| Feature | App configuration |
| --- | --- |
| Trip recording and detection | Add `NSLocationWhenInUseUsageDescription` and request location access in your app. For automatic detection in the background, add `NSLocationAlwaysAndWhenInUseUsageDescription`, request Always access, and enable **Background Modes → Location updates**. |
| Motion-based detection | Add `NSMotionUsageDescription` for Motion & Fitness access. |
| Bluetooth vehicle detection | Add `NSBluetoothAlwaysUsageDescription` before SDK setup, which starts a nearby Bluetooth scan. |

## Quick start

Use the license key and integration settings supplied by Kruzr. Set up the SDK first, then register the signed-in driver. Start trip monitoring after registration succeeds if your app uses automatic recording.

```swift
import KruzrModule

func configureKruzr360(licenseKey: String, user: RegisterUserRequestModel,
                       delegate: Kruzr360Delegate? = nil) {
    let sdk = Kruzr360.sharedInstance
    let configuration = Kruzr360Configuration(licenseKey: licenseKey, isILSDK: false)

    sdk.setup(withConfig: configuration, delegate: delegate) { ready, setupError in
        guard ready else {
            print("Kruzr360 setup failed:", setupError?.localizedDescription ?? "Unknown error")
            return
        }

        sdk.registerUser(user: user) { registeredUser, error in
            if let error {
                print("Kruzr360 registration failed:", error.code, error.details)
                return
            }
            guard registeredUser != nil else { return }
            sdk.initiatingTripMonitoring()
        }
    }
}

let driver = RegisterUserRequestModel(
    driverId: "driver-123",
    name: "Sample Driver",
    companyName: "YOUR_COMPANY",
    countryCode: "IN",
    email: "driver@example.com"
)

configureKruzr360(licenseKey: "YOUR_LICENSE_KEY", user: driver)
```

Replace the sample driver values with your signed-in user's details. Use a stable `driverId` from your app. The optional `profileTier` argument takes a [`UserProfileTier`](KruzrModule/Models/AchievementTier.swift).

For a returning user, call `setup` and use `isLoggedIn(delegate:)` to check the saved session. Resume monitoring from the success callback or register the driver if needed. Call `logout()` when the driver signs out. Keep a strong reference to your delegate in the app because the SDK stores it weakly.

### Configuration defaults

Set these properties on [`Kruzr360Configuration`](KruzrModule/Models/Kruzr360Configuration.swift) before setup. The SDK can preserve previously changed trip and sync preferences.

| Property | Default | Effect |
| --- | --- | --- |
| `shouldTripAutoStart` | `true` | Automatically starts recording when driving is detected. |
| `shouldTripAutoEnd` | `true` | Enables automatic trip ending. |
| `dataSyncPref` | `false` | Set to `true` to restrict file sync to Wi-Fi. |
| `allowEventSyncRealTime` | `false` | Enables real-time event sync when set to `true`. |
| `shouldTripAutoStartIfVehicleConnected` | `false` | Requires a qualifying vehicle connection for automatic starts when enabled. |

## Trips and sync

For manual recording, set `shouldTripAutoStart = false` before setup or use `setTripAutoStart(autoStart: false)` to change the saved setting. After signing in and granting location access, call `startTrip(clientTripExtra:afterCompletion:)` with `nil` if you have no metadata. Call `stopTrip()` when the driver ends the trip.

```swift
let sdk = Kruzr360.sharedInstance
sdk.startTrip(clientTripExtra: nil) { started, error in
    if let error {
        print("Trip start failed:", error.code, error.details)
        return
    }
    if started == true {
        print("Trip recording started")
    }
}
```

Implement [`Kruzr360Delegate`](KruzrModule/Kruzr360.swift) to keep your trip screen in sync. Use `didTripStart()` to show that recording has started, `didTripCreate(tripId:)` to capture the app trip ID after server creation, and `didTripEnd()` to update the UI when recording ends. The delegate also reports detected starts, failed starts, and file upload activity.

| What you need | API |
| --- | --- |
| Trip history | `getTripList(limit:offset:completion:)`. Start at offset zero and advance through pages. |
| Trip details, route, stats, or events | `getTripDetailsById`, `getTripRouteById`, `getTripStatsById`, or `getTripEventsById` with the trip ID. |
| Pending uploads | `getPendingFilesCount()` and `getPendingFilesSize()`. Use `syncTripData()` to trigger synchronization and [`FileUploderDelegate`](KruzrModule/Kruzr360.swift) to receive progress callbacks. |
| Connected vehicles | Discover devices with `scanForNearbyDevices`, save them with `saveVehicle`, and list them with `getAllVehicles()`. |
| Leaderboards, achievements, and rewards | `getLeaderboard`, `getCurrentUserLeaderboardRanking`, `getUserStreak`, `getAchievements`, `getAvailableRewards`, and `getEarnedRewards`. |

### Handle SDK errors

Most data APIs return an optional value and an optional [`Kruzr360Error`](KruzrModule/Managers/Network/ApiDataManager.swift). Check `error` first, then unwrap the returned value. Use `error.code` for branching and compare it with the raw value from the [`Kruzr360ErrorCode`](KruzrModule/Enums/Kruzr360ErrorCode.swift) catalog. For UI changes, move to the main queue unless the API guarantees it. The setup callback reports a Swift `Error?`.

## Driving insights

Use `getTripInsights(id:completion:)` for one trip or `getDataRangeInsights(startDate:endDate:completion:)` for a driver's activity over a date range. Both return [`DrivingInsights`](KruzrModule/Models/InsightsResponse.swift), which exposes safety, performance, efficiency, and other insights when available.

Pass `Date` values in chronological order with at most three calendar months between them. The SDK sends UTC ISO-8601 timestamps. An invalid range returns `KRZ_2005` without making a network request. See [`Kruzr360ErrorCode.invalidRequestParameters`](KruzrModule/Enums/Kruzr360ErrorCode.swift).

Use `getAggregatedDrivingScore`, `getAggregatedDistance`, or `getAggregatedDriveTime` for time series. The overloads with `periodicalType` accept a [`PeriodicalType`](KruzrModule/Managers/Network/ApiDataManager.swift) to select the reporting interval.

## First Notice of Loss (FNOL)

FNOL lets your app create and read insurance claims, attach photos, and look up emergency contacts. Set up the SDK and sign in the driver before using these APIs. All FNOL completions run on the main queue and return `(value, Kruzr360Error?)`.

### Create or retrieve a claim

The request example uses [`AccidentType`](KruzrModule/Fnol/Enums/AccidentType.swift), [`CrashType`](KruzrModule/Fnol/Enums/CrashType.swift), [`DriverType`](KruzrModule/Fnol/Enums/DriverType.swift), and [`OtherDriverWilling`](KruzrModule/Fnol/Enums/OtherDriverWilling.swift). If you include the other vehicle's details, select an [`OtherVehicleType`](KruzrModule/Fnol/Enums/OtherVehicleType.swift).

To associate a claim with a trip, pass the app trip ID provided by `didTripCreate(tripId:)`. The trip must already exist on the server. To file a standalone claim, omit `appTripId` or pass `nil`. Supply the incident time and location from your claim form.

```swift
let request = FnolRequest(
    appTripId: tripId,
    crashDetails: FnolCrashDetails(
        crashTime: incidentTime,
        latitude: location?.coordinate.latitude,
        longitude: location?.coordinate.longitude,
        accidentType: .vehicleCollision,
        crashType: .rearEnd
    ),
    vehicleDetails: FnolVehicleDetails(vehicleName: "My car", vehicleNumber: "KA01AB1234"),
    driverDetails: FnolDriverDetails(driverType: .self, driverName: "Driver", driverPhone: "9999999999"),
    otherDriverWilling: .no
)

Kruzr360.sharedInstance.createFnol(request: request) { fnolId, error in
    if let error = error {
        print("Claim failed: \(error.code) - \(error.details)")
        return
    }
    // Retain fnolId for photo uploads and claim details.
    print(fnolId ?? "")
}

Kruzr360.sharedInstance.getFnolIdForTrip(appTripId: tripId) { fnolId, error in
    // nil ID with nil error means this trip has no claim yet.
}
```

The [`FnolRequest`](KruzrModule/Fnol/Models/FnolRequest.swift) sends dates as UTC timestamps with milliseconds and derives the witness flag from witness details. Use `nil` for missing optional text.

When either coordinate is absent, creation requests a current location with a
20-second timeout using the app's existing location permission. It does not
present a permission prompt. A missing location returns `KRZ_5005`. Missing
`crashArea` triggers a best-effort reverse-geocoding lookup with a 5-second
limit; failure does not block submission. Supply the crash coordinates when
available so the claim describes the accident location.

Identical prepared request bodies use a deterministic SHA-256 idempotency key.
If the server reports `FNOL_ALREADY_EXISTS` and the request has an `appTripId`,
creation looks up and returns the existing claim ID. Without a trip ID, this
error is returned directly as `KRZ_5001`.

### Upload photos and read claims

```swift
Kruzr360.sharedInstance.uploadFnolPhoto(
    fnolId: fnolId, imageType: .damage,
    photo: localPhotoURL, capturedAt: capturedAt
) { photoId, error in
    // Success means the photo is uploaded and completion is acknowledged.
}

Kruzr360.sharedInstance.getFnolList(cursor: nil, limit: 20) { page, error in
    // page?.items contains this page; pass page?.nextCursor for the next page.
}

Kruzr360.sharedInstance.getFnolDetails(fnolId: fnolId) { details, error in
    // Photo groups: collisionPhotos, damagePhotos, platePhotos, roadPhotos.
    // Returned photo URLs are valid for one hour.
}
```

Use a local JPEG, PNG, HEIC, or HEIF file and choose a category from [`FnolImageType`](KruzrModule/Fnol/Enums/FnolImageType.swift). Upload uses the claim ID. Failed uploads return an error to the caller for retry in your app.

### Emergency contacts

```swift
Kruzr360.sharedInstance.getEmergencyContacts(latitude: 12.97, longitude: 77.59) { response, error in
    // response?.partnerHospitals: name, number, distance (km), location.
    // response?.ambulance and response?.roadSideAssistance: name, number.
}

// Omit either or both coordinates to use the current location:
Kruzr360.sharedInstance.getEmergencyContacts { response, error in
    // Use the contacts returned for the current location.
}
```

If either coordinate is missing, the SDK requests the current location using the app’s existing permission and a 20-second timeout. See the [`Kruzr360ErrorCode`](KruzrModule/Enums/Kruzr360ErrorCode.swift) catalog for these claim and location errors.

| Code | Error |
| --- | --- |
| `KRZ_5001` | A claim already exists and its ID could not be recovered |
| `KRZ_5002` | Claim not found |
| `KRZ_5003` | Maximum of 12 photos for this image type reached |
| `KRZ_5004` | Invalid photo or server photo size limit exceeded |
| `KRZ_5005` | Crash location unavailable |

A missing trip, including `404 UPSTREAM_REJECTED`, maps to `KRZ_4003`.
Connectivity, authentication, and HTTP failures use the existing SDK error
catalog. Malformed successful responses return `KRZ_2006`.

Run the isolated FNOL contract checks with `Tests/run-fnol-tests.sh`. They use
simulated API/storage responses and do not create claims on the server.

## Enum reference

Open an enum’s Swift source to see its cases and any raw values.

| Area | Enum definitions |
| --- | --- |
| Trip recording | [`TripStartMode`](KruzrModule/Enums/TripStartMode.swift), [`TripState`](KruzrModule/Enums/TripState.swift), [`Mode`](KruzrModule/Enums/Mode.swift), [`MotionState`](KruzrModule/DriveDetectionModule/StateManager.swift), [`PermissionStatus`](KruzrModule/DriveDetectionModule/StateManager.swift), [`LOCATION_FREQUENCY`](KruzrModule/DriveDetectionModule/GpsActivityManager.swift) |
| Driving insights and events | [`PeriodicalType`](KruzrModule/Managers/Network/ApiDataManager.swift), [`Geometry`](KruzrModule/Models/PossibleInterventions.swift) |
| Driver profile and achievements | [`UserProfileTier`](KruzrModule/Models/AchievementTier.swift), [`AchievementTier`](KruzrModule/Models/AchievementTier.swift) |
| FNOL claims and photos | [`AccidentType`](KruzrModule/Fnol/Enums/AccidentType.swift), [`CrashType`](KruzrModule/Fnol/Enums/CrashType.swift), [`DriverType`](KruzrModule/Fnol/Enums/DriverType.swift), [`OtherDriverWilling`](KruzrModule/Fnol/Enums/OtherDriverWilling.swift), [`OtherVehicleType`](KruzrModule/Fnol/Enums/OtherVehicleType.swift), [`FnolImageType`](KruzrModule/Fnol/Enums/FnolImageType.swift) |
| Errors | [`Kruzr360ErrorCode`](KruzrModule/Enums/Kruzr360ErrorCode.swift), [`Kruzr360ErrorGroup`](KruzrModule/Enums/Kruzr360ErrorCode.swift) |
| Synchronization and communication | [`DataSync`](KruzrModule/Models/DrivingBehaviourScoreChange.swift), [`Intent`](KruzrModule/Managers/IntentManager.swift), [`MessageType`](KruzrModule/Managers/CommunicationManager.swift) |

## Structured lifecycle logs

All app events use `Kruzr360Logger` and a single serialized file writer.
Lines contain a UTC timestamp, severity, event name, and sorted `key=value`
fields. Values are JSON-escaped; this is not a JSON object per line.

```text
2026-09-02T10:01:01.000Z INFO SDK_EVENT action="started" category="trip" result="success" tripId="42_100"
```

Structured log events print to the debugger console and are also written to the
authenticated user's log file. Verbose and debug messages print to the console
but are not persisted. File logging starts after successful authentication and
stops on logout; files rotate after 5,000 lines and are closed before ZIP
upload. During sync, older inactive text files are zipped before the uploader
scans for ZIPs; the active session file stays open. On a new app session, old
text files are zipped when logging starts.
Avoid logging raw request/response bodies, credentials, upload URLs, or speech
transcripts.

## Rename migration

The following project-level identifiers changed in this release:

| Previous name | New name |
| --- | --- |
| `KruzrTripFramework` project | `KruzrModule` project |
| `KruzrTripFramework.xcworkspace` | `KruzrModule.xcworkspace` |
| `KruzrTripFramework.framework` | `KruzrModule.framework` |
| `KruzrTripFramework` target and scheme | `KruzrModule` target and scheme |
| `KruzrTripFrameworkConfigruration` | `Kruzr360Configuration` |
| `ClientKruzrTripFrameworkConfigrurationMemory` | `ClientKruzr360ConfigurationMemory` |

Update framework imports in consuming applications:

```swift
// Before
import KruzrTripFramework

// After
import KruzrModule
```

If the framework is embedded manually, remove the old
`KruzrTripFramework.framework`, add `KruzrModule.framework`, and verify the new
framework appears under **Frameworks, Libraries, and Embedded Content**.

After migrating, clean the Xcode build folder and remove any cached references
to the old module from custom build scripts, CI configuration, or archive
commands.

### Public API migration

The main SDK API uses the Kruzr360 product name:

| Previous API | Current API |
| --- | --- |
| `TripManager` | `Kruzr360` |
| `TripManagerDelegate` | `Kruzr360Delegate` |
| `KruzrError` | `Kruzr360Error` |
| `KruzrErrorCode` | [`Kruzr360ErrorCode`](KruzrModule/Enums/Kruzr360ErrorCode.swift) |
| `KruzrErrorGroup` | [`Kruzr360ErrorGroup`](KruzrModule/Enums/Kruzr360ErrorCode.swift) |

`TripManager` and `TripManagerDelegate` remain available as deprecated Swift
type aliases. New integrations should use `Kruzr360` and `Kruzr360Delegate`.
The error types and configuration class must be migrated to their Kruzr360
names.

## Build and publish the XCFramework

Run from the repository root with Xcode selected as the active developer tools.

```sh
./scripts/build-xcframework.sh
```

The script archives Release builds for iOS and iOS Simulator, then writes the
XCFramework and a local binary package to `dist/BinaryPackage/`. To verify it
in an app, add that directory as a local package and use the `KruzrModule`
product. The script also writes `dist/KruzrModule.xcframework.zip` and prints its
SwiftPM checksum.

For a remote binary release, choose the final HTTPS URL for the versioned ZIP
and supply it when building.

```sh
KRUZR_BINARY_URL=https://downloads.example.com/VERSION/KruzrModule.xcframework.zip \
  ./scripts/build-xcframework.sh
```

1. Upload `dist/KruzrModule.xcframework.zip` to the exact URL in the manifest.
   Preserve the ZIP bytes so its checksum stays valid.
2. Commit the generated `dist/BinaryPackage/Package.swift` to the root of the
   binary distribution repository and push a semantic version tag for that
   commit. Keep the source package manifest at the root of this SDK repository.
3. Add the binary distribution repository URL to your app in Xcode and select
   the released version. Link one `KruzrModule` product per app target.

## Validate the framework

Open `Package.swift` in Xcode from the repository root. Select the
`KruzrModule` scheme, choose an iOS device or simulator destination, and build.
For an integration check, build the consuming app and verify SDK initialization
with an existing trip database.
