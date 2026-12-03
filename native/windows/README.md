Camera availability uses Windows video capture device enumeration; it does not imply privacy permission. Capture is unsupported: the Windows capture UI requires host window integration and asynchronous lifecycle management.

Build with `cargo xwin build --release --target x86_64-pc-windows-msvc`. Windows runtime behavior has not been tested.
