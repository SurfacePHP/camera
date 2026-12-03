package dev.surfacephp.plugins.camera;

import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.provider.MediaStore;
import dev.surfacephp.app.SurfacePlugin;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.function.Consumer;
import org.json.JSONException;
import org.json.JSONObject;

public final class CameraPlugin implements SurfacePlugin {
    private static final int REQUEST_CAPTURE = 4101;
    private Consumer<JSONObject> pending;
    private File captureDirectory;

    @Override
    public void call(Activity activity, String operation, JSONObject payload,
                     Consumer<JSONObject> complete) {
        switch (operation) {
            case "isAvailable":
                complete.accept(success(activity.getPackageManager()
                    .hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY)));
                return;
            case "capture":
                if (pending != null) {
                    complete.accept(error("A camera capture is already pending"));
                    return;
                }
                pending = complete;
                captureDirectory = new File(activity.getFilesDir(), "camera");
                try {
                    activity.startActivityForResult(
                        new Intent(MediaStore.ACTION_IMAGE_CAPTURE), REQUEST_CAPTURE);
                } catch (RuntimeException exception) {
                    pending = null;
                    captureDirectory = null;
                    complete.accept(error("Cannot open the system camera"));
                }
                return;
            default:
                complete.accept(error("Unknown camera operation: " + operation));
        }
    }

    @Override
    public void onActivityResult(int requestCode, int resultCode, Intent data) {
        if (requestCode != REQUEST_CAPTURE || pending == null) return;

        Consumer<JSONObject> complete = pending;
        File directory = captureDirectory;
        pending = null;
        captureDirectory = null;
        if (resultCode != Activity.RESULT_OK) {
            complete.accept(success(false));
            return;
        }

        File file = null;
        JSONObject response;
        try {
            Bitmap bitmap = data == null || data.getExtras() == null
                ? null : data.getExtras().getParcelable("data", Bitmap.class);
            if (bitmap == null) {
                complete.accept(error("Camera returned no image"));
                return;
            }

            if (!directory.isDirectory() && !directory.mkdirs()) {
                throw new IOException("Cannot create camera directory");
            }
            file = File.createTempFile("capture-", ".jpg", directory);
            try (FileOutputStream output = new FileOutputStream(file)) {
                if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 90, output)) {
                    throw new IOException("Cannot encode camera image");
                }
            }
            response = success(file.getAbsolutePath());
        } catch (IOException | RuntimeException exception) {
            if (file != null) file.delete();
            response = error("Cannot save camera image");
        }
        complete.accept(response);
    }

    private static JSONObject success(Object value) {
        return envelope(true, "value", value);
    }

    private static JSONObject error(String message) {
        return envelope(false, "error", message);
    }

    private static JSONObject envelope(boolean ok, String key, Object value) {
        try {
            return new JSONObject().put("ok", ok).put(key, value);
        } catch (JSONException exception) {
            throw new IllegalStateException(exception);
        }
    }
}
