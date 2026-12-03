<?php

declare(strict_types=1);

namespace Surface\Camera;

use Surface\Native;
use Surface\NativeRequest;

final class Camera
{
    /** Request resolving to whether the device has camera hardware. */
    public static function isAvailable(): NativeRequest
    {
        return Native::request('camera', 'isAvailable');
    }

    /** Request resolving to the app-private JPEG thumbnail path, or false if cancelled. */
    public static function capture(): NativeRequest
    {
        return Native::request('camera', 'capture');
    }
}
