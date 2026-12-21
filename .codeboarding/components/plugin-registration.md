---
component_id: 1
component_name: Plugin Registration
---

# Plugin Registration

## Component Description

Registers Flutter plugins with the Android FlutterEngine instance at runtime.

---

## Key References:

### /home/robert-hyprland/Documents/Scanner_app/scanner_app/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java (lines 15-29)
```
public final class GeneratedPluginRegistrant {
  private static final String TAG = "GeneratedPluginRegistrant";
  public static void registerWith(@NonNull FlutterEngine flutterEngine) {
    try {
      flutterEngine.getPlugins().add(new dev.steenbakker.mobile_scanner.MobileScannerPlugin());
    } catch (Exception e) {
      Log.e(TAG, "Error registering plugin mobile_scanner, dev.steenbakker.mobile_scanner.MobileScannerPlugin", e);
    }
    try {
      flutterEngine.getPlugins().add(new io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin());
    } catch (Exception e) {
      Log.e(TAG, "Error registering plugin shared_preferences_android, io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin", e);
    }
  }
}
```


## Source Files:

- `android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`

