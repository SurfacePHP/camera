use serde_json::{json, Value};
use std::ffi::{c_char, CStr, CString};
type ResultValue = Result<Value, String>;

#[no_mangle]
pub extern "C" fn surface_plugin_abi_version() -> u32 {
    1
}
#[no_mangle]
pub extern "C" fn surface_plugin_id() -> *const c_char {
    b"camera\0".as_ptr().cast()
}
#[no_mangle]
pub unsafe extern "C" fn surface_plugin_call(
    operation: *const c_char,
    payload: *const c_char,
) -> *mut c_char {
    let result = std::panic::catch_unwind(|| -> ResultValue {
        if operation.is_null() || payload.is_null() {
            return Err("Invalid request".into());
        }
        let operation = CStr::from_ptr(operation)
            .to_str()
            .map_err(|_| "Invalid operation")?;
        let payload: Value = serde_json::from_slice(CStr::from_ptr(payload).to_bytes())
            .map_err(|_| "Invalid payload")?;
        call(operation, &payload)
    })
    .unwrap_or_else(|_| Err("Plugin failed".into()));
    let envelope = match result {
        Ok(value) => json!({"ok": true, "value": value}),
        Err(error) => json!({"ok": false, "error": error}),
    };
    CString::new(envelope.to_string()).unwrap().into_raw()
}
#[no_mangle]
pub unsafe extern "C" fn surface_plugin_free(response: *mut c_char) {
    if !response.is_null() {
        drop(CString::from_raw(response));
    }
}

fn call(operation: &str, payload: &Value) -> ResultValue {
    let operation = operation.to_owned();
    let payload = payload.clone();
    std::thread::spawn(move || {
        use windows::Win32::System::WinRT::{RoInitialize, RoUninitialize, RO_INIT_MULTITHREADED};
        unsafe { RoInitialize(RO_INIT_MULTITHREADED) }.map_err(|e| e.to_string())?;
        struct Apartment;
        impl Drop for Apartment {
            fn drop(&mut self) {
                unsafe { RoUninitialize() }
            }
        }
        let _apartment = Apartment;
        platform_call(&operation, &payload).map_err(|e| e.to_string())
    })
    .join()
    .map_err(|_| "Windows worker failed".to_owned())?
}
use windows::Win32::{Media::MediaFoundation::*, System::Com::CoTaskMemFree};

fn camera_available() -> windows::core::Result<bool> {
    unsafe {
        MFStartup(MF_VERSION, MFSTARTUP_LITE)?;
        struct MediaFoundation;
        impl Drop for MediaFoundation {
            fn drop(&mut self) {
                unsafe {
                    let _ = MFShutdown();
                }
            }
        }
        let _media_foundation = MediaFoundation;
        let mut attributes = None;
        MFCreateAttributes(&mut attributes, 1)?;
        let attributes = attributes.ok_or_else(|| {
            windows::core::Error::from_hresult(windows::core::HRESULT(0x80004005u32 as i32))
        })?;
        attributes.SetGUID(
            &MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE,
            &MF_DEVSOURCE_ATTRIBUTE_SOURCE_TYPE_VIDCAP_GUID,
        )?;
        let mut devices = std::ptr::null_mut();
        let mut count = 0;
        MFEnumDeviceSources(&attributes, &mut devices, &mut count)?;
        if !devices.is_null() {
            for index in 0..count as usize {
                drop((*devices.add(index)).take());
            }
            CoTaskMemFree(Some(devices.cast()));
        }
        Ok(count > 0)
    }
}
fn platform_call(operation: &str, _: &Value) -> windows::core::Result<Value> {
    match operation {
        "isAvailable" => Ok(json!(camera_available()?)),
        "capture" => Err(windows::core::Error::new(
            windows::core::HRESULT(0x80004001u32 as i32),
            "Camera capture requires host window integration",
        )),
        _ => Err(windows::core::Error::from_hresult(windows::core::HRESULT(
            0x80070057u32 as i32,
        ))),
    }
}
