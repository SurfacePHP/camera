mod abi;

use serde_json::{json, Value};

fn dispatch(operation: &str, _: &Value) -> Result<Value, String> {
    match operation {
        "isAvailable" => Ok(json!(false)),
        "capture" => Err("Linux has no portable system camera capture chooser returning a user-approved JPEG thumbnail.".into()),
        _ => Err("Unknown camera operation.".into()),
    }
}
