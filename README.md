# SurfacePHP Camera

Optional MIT-licensed Android camera plugin. Install with `composer require surfacephp/camera`.

```php
use Surface\Camera\Camera;

Camera::isAvailable()->then(function (bool $available): void {
    // Enable or disable the capture control.
});

// Call in the capture button's action.
Camera::capture()->then(
    function (string $path): void {
        // JPEG saved in the app's private files/camera directory.
    },
    function (Throwable $error): void {
        // Handle cancellation or failure.
    }
);
```

Both methods return `Surface\NativeRequest`. Use `then()` in an app event loop,
or `poll()` followed by `result()` once the request completes.

| Method | Operation | Successful result |
| --- | --- | --- |
| `isAvailable()` | `isAvailable` | Boolean indicating camera hardware |
| `capture()` | `capture` | Absolute path to a JPEG thumbnail |

Android 13+ is supported. Capture opens the system camera for explicit user
interaction; there is no silent capture and no camera or storage permission.
The hardware check does not guarantee that a usable system camera app is
installed. Capture can fail if the camera app is missing or returns no
thumbnail. Only one capture may be pending; cancellation is an error.
Full-resolution photos, video, and gallery selection are not supported.
The caller owns the saved private file and can delete it when no longer needed.
Pending requests do not survive app process death. Other platforms are unsupported.

## Development

Run `composer test` after installing dependencies. Java sources compile against
Android SDK 36 and the SurfacePHP Android `SurfacePlugin` interface.
