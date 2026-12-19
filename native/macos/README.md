`bash build.sh /absolute/path/libsurface_plugin_camera.dylib` builds the v1 ABI
on macOS 11+; optionally set `SURFACE_MACOS_ARCH`.

`isAvailable` checks AVFoundation video capture hardware. `capture` opens
the ImageKit camera sheet after permission, returning a private temporary
JPEG or false on cancellation. Requires NSCameraUsageDescription and, in
App Sandbox, the camera entitlement. Full resolution uses the picker output.
