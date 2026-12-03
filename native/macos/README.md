`bash build.sh /absolute/path/libsurface_plugin_camera.dylib` builds the v1 ABI
on macOS 11+; optionally set `SURFACE_MACOS_ARCH`.

`isAvailable` checks AVFoundation video capture hardware. `capture` explicitly
fails until an asynchronous capture session and user-facing preview can be
integrated into the host.
