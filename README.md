# Kruzr360 iOS SDK

## iOS compatibility

- **Minimum deployment target:** iOS 18.6.
- **Supported architectures:** arm64 on iOS devices, arm64 and x86_64 on iOS Simulator.
- **Build tools:** The package manifest uses Swift tools 5.9. The bundled XCFramework was built with Xcode 27.2.

## Add the SDK to your Xcode project

1. In Xcode, open **File → Add Package Dependencies**.
2. Paste `https://github.com/iOS-Kruzr/kruzr-module.git` into the search field.
3. Select **Branch** as the dependency rule and enter `main`.
4. Click **Add Package** and add the **KruzrModule** product to your app target.
5. Add `import KruzrModule` to the Swift files that use the SDK.

To use a local checkout, choose **Add Local** in the package dialog and select the folder containing `Package.swift`.

Set the usage descriptions in your app target before initializing the SDK or starting trip monitoring.

| Feature | App configuration |
| --- | --- |
| Trip recording | Add `NSLocationWhenInUseUsageDescription` and request location access. |
| Automatic detection in the background | Add `NSLocationAlwaysAndWhenInUseUsageDescription`, request Always access, and enable **Background Modes → Location updates**. |
| Motion-based detection | Add `NSMotionUsageDescription` for Motion & Fitness access. |
| Bluetooth scanning | Add `NSBluetoothAlwaysUsageDescription` before SDK setup, which starts a nearby Bluetooth scan. |

## About the SDK

Kruzr360 detects and records driving trips and gives your app access to trip history, routes, and driving insights. It also supports vehicle management, leaderboards, rewards, and First Notice of Loss (FNOL) insurance claims. Use `Kruzr360.sharedInstance` to access the SDK.

## Key methods

### Set up the SDK and start automatic monitoring

Build the user model from your signed-in driver's details and use a stable driver ID from your app. Use the license key and integration settings provided by Kruzr.

```swift
import KruzrModule

func configureKruzr360(
    licenseKey: String,
    user: RegisterUserRequestModel,
    delegate: Kruzr360Delegate? = nil
) {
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
```

Call `initiatingTripMonitoring()` if your app uses automatic trip recording. If you pass a delegate, keep a strong reference to it in your app.

### Record trips and retrieve data

| Method | Purpose |
| --- | --- |
| `startTrip(clientTripExtra:afterCompletion:)` / `stopTrip()` | Manually start and stop recording. Pass `nil` when you have no trip metadata. |
| `getTripList(limit:offset:completion:)` | Load trip history. Start at offset zero and advance through pages. |
| `getTripRouteById(id:completion:)` | Fetch a recorded trip's route. |
| `getTripInsights(id:completion:)` | Fetch driving insights for a trip. |
| `createFnol(request:completion:)` | Submit an insurance claim. |
| `logout()` | End the SDK session when the driver signs out. |

For manual recording, set `shouldTripAutoStart` to `false` before setup or call `setTripAutoStart(autoStart: false)` to change the saved setting.
