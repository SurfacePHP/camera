package dev.surfacephp.plugins.camera;

import android.app.Activity;
import android.content.ClipData;
import android.net.Uri;
import android.graphics.BitmapFactory;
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
    private File output;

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
                    Intent intent = new Intent(MediaStore.ACTION_IMAGE_CAPTURE);
                    if (payload.optBoolean("fullResolution")) {
                        File staging = new File(activity.getCacheDir(), "nsh-output");
                        if (!staging.isDirectory() && !staging.mkdirs()) throw new IOException();
                        output = File.createTempFile("capture-", ".jpg", staging);
                        Uri uri = new Uri.Builder().scheme("content").authority(activity.getPackageName() + ".files")
                            .appendPath(output.getCanonicalPath()).build();
                        intent.putExtra(MediaStore.EXTRA_OUTPUT, uri);
                        intent.setClipData(ClipData.newRawUri("photo", uri));
                        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
                    }
                    activity.startActivityForResult(intent, REQUEST_CAPTURE);
                } catch (IOException | RuntimeException exception) {
                    if (output != null) output.delete();
                    output = null;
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
        File photo = output;
        output = null;
        pending = null;
        captureDirectory = null;
        if (resultCode != Activity.RESULT_OK) {
            if (photo != null) photo.delete();
            complete.accept(success(false));
            return;
        }

        File file = null;
        JSONObject response;
        try {
            if (!directory.isDirectory() && !directory.mkdirs()) {
                throw new IOException("Cannot create camera directory");
            }
            if (photo != null) {
                BitmapFactory.Options bounds = new BitmapFactory.Options();
                bounds.inJustDecodeBounds = true;
                BitmapFactory.decodeFile(photo.getAbsolutePath(), bounds);
                if (bounds.outWidth <= 0 || bounds.outHeight <= 0 || !"image/jpeg".equals(bounds.outMimeType)) {
                    throw new IOException("Invalid JPEG");
                }
                file = File.createTempFile("capture-", ".jpg", directory);
                if (!photo.renameTo(file)) throw new IOException("Cannot move photo");
            } else {
                Bitmap bitmap = data == null || data.getExtras() == null
                    ? null : data.getExtras().getParcelable("data", Bitmap.class);
                if (bitmap == null) throw new IOException("Camera returned no image");
                file = File.createTempFile("capture-", ".jpg", directory);
                try (FileOutputStream stream = new FileOutputStream(file)) {
                    if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 90, stream)) {
                        throw new IOException("Cannot encode camera image");
                    }
                }
            }
            response = success(file.getAbsolutePath());
        } catch (IOException | RuntimeException exception) {
            if (file != null) file.delete();
            response = error("Cannot save camera image");
        } finally {
            if (photo != null) photo.delete();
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
