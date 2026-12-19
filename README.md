<p align="center">
  <a href="https://github.com/SurfacePHP/surface"><img src="docs/banner.svg" alt="SurfacePHP Camera" width="100%"></a>
</p>

<p align="center"><strong>Capture a JPEG with the system camera and save it in your app’s private storage.</strong></p>

<p align="center">
  <a href="https://packagist.org/packages/surfacephp/camera"><img alt="Packagist downloads" src="https://img.shields.io/packagist/dt/surfacephp/camera?style=flat-square&amp;logo=packagist"></a>
</p>

<p align="center">
  <a href="#installation">Installation</a> ·
  <a href="#usage">Usage</a> ·
  <a href="src/Camera.php">PHP API</a> ·
  <a href="https://github.com/SurfacePHP/surface/blob/main/docs/plugins.md">Plugin guide</a> ·
  <a href="LICENSE">MIT</a> ·
  <a href="#sponsors">Sponsors</a>
</p>

## Installation

```sh
composer require surfacephp/camera
```

Rebuild your app. [Platform support](https://github.com/SurfacePHP/surface/blob/main/docs/plugin-platforms.md)

The iOS development backend presents the system camera and returns a
temporary JPEG path or `false` on cancellation. Set an app-specific
`SURFACE_APPLE_NSCameraUsageDescription` before building for a device.

## Usage

From a capture button, request the original resolution:

```php
use Surface\Camera\Camera;

Camera::capture(fullResolution: true)->then(
    fn (string|false $path) => print $path === false ? 'Cancelled' : basename($path),
    fn (Throwable $error) => error_log($error->getMessage()),
);
```

<details>
<summary>API notes and limitations</summary>

Both methods return `Surface\NativeRequest`. Use `then()` in an app event loop,
or `poll()` followed by `result()` once the request completes.

| Method | Operation | Successful result |
| --- | --- | --- |
| `isAvailable()` | `isAvailable` | Boolean indicating camera hardware |
| `capture()` | `capture` | Private JPEG thumbnail path or `false` on cancellation |
| `capture(fullResolution: true)` | `capture` | Private JPEG path from the camera's output URI or `false` on cancellation |

Android 13+ is supported. Capture opens the system camera for explicit user
interaction. This package declares no camera or storage permission. If another
plugin declares `CAMERA`, request it before capture.
The hardware check does not guarantee that a usable system camera app is
installed. Capture can fail if the camera app is missing or returns no
valid image. Only one capture may be pending. Delete saved files when no longer needed.
For gallery selection, use [Photos](https://github.com/SurfacePHP/photos). Video capture is unavailable.
Pending requests do not survive app process death.

### Development

Run `composer test` after installing dependencies. Java sources compile against
Android SDK 36 and the SurfacePHP Android `SurfacePlugin` interface.

</details>

## Sponsors

**Fully funded by [Layeron](https://layeron.dev).** · [Open Collective](https://opencollective.com/surfacephp) · [Become a sponsor](https://github.com/SurfacePHP/surface#sponsors)


## Desktop support

Linux and Windows require FFmpeg on PATH with V4L2 or DirectShow. The first detected device is used after confirmation via Zenity or Windows PowerShell. There is no live preview. fullResolution retains the driver default frame size; otherwise width is capped at 640. Supply SURFACE_DATA_DIR or SURFACE_APP_ID. Delete returned JPEGs after use.
