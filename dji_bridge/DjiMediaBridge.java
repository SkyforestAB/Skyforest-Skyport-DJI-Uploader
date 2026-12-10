package se.skyforest.skyport_dji_uploader.dji;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import dji.sdk.keyvalue.value.camera.CameraStorageLocation;
import dji.sdk.keyvalue.value.camera.DateTime;
import dji.sdk.keyvalue.value.common.ComponentIndexType;
import dji.v5.common.callback.CommonCallbacks;
import dji.v5.common.error.IDJIError;
import dji.v5.manager.datacenter.MediaDataCenter;
import dji.v5.manager.datacenter.media.MediaFile;
import dji.v5.manager.datacenter.media.MediaFileDownloadListener;
import dji.v5.manager.datacenter.media.MediaFileFilter;
import dji.v5.manager.datacenter.media.MediaFileListDataSource;
import dji.v5.manager.datacenter.media.PullMediaFileListParam;
import dji.v5.manager.interfaces.IMediaManager;

/**
 * The thin layer between the app and DJI's Mobile SDK v5: list the photos on the drone's card,
 * copy the originals to the controller, delete photos from the card.
 *
 * NOT BUILT OR RUN YET. It is written against the calls DJI's own sample uses (MSDK 5.21.0,
 * open-pilot-flighttask-sample/.../MediaManager.kt and android-sdk-v5-sample/.../MediaFragment.kt)
 * and is kept outside the Android build until the SDK is added to the project
 * (see README.md in this folder). The Flutter side reaches it through a MethodChannel that
 * still has to be written; the method names here are what that channel will call.
 */
public final class DjiMediaBridge {

    /** Called back on whatever thread the SDK uses; the channel layer hops to the main thread. */
    public interface ListCallback {
        void onPhotos(List<Map<String, Object>> photos);
        void onError(String message);
    }

    public interface DownloadCallback {
        /** bytesDone and bytesTotal are for this one photo. */
        void onProgress(long bytesDone, long bytesTotal);
        void onDone(File file);
        void onError(String message);
    }

    public interface DoneCallback {
        void onDone();
        void onError(String message);
    }

    private final IMediaManager manager = MediaDataCenter.getInstance().getMediaManager();
    private final Map<String, MediaFile> filesById = new HashMap<>();

    public DjiMediaBridge() {
        manager.setMediaFileDataSource(
                new MediaFileListDataSource.Builder()
                        .setIndexType(ComponentIndexType.LEFT_OR_MAIN)
                        .setLocation(CameraStorageLocation.SDCARD)
                        .build());
    }

    /**
     * Lists every photo on the card. Each entry: id ("dirIndex-fileIndex"), name, folderIndex,
     * sizeBytes, takenAtMillis.
     *
     * The list carries no position. Picking photos by polygon BEFORE downloading therefore
     * needs another source for each photo's position (the photo's XMP/EXIF, or the flight's
     * own track); until that is settled, the app groups by time and filters by position after
     * the download.
     */
    public void listPhotos(final ListCallback callback) {
        PullMediaFileListParam param = new PullMediaFileListParam.Builder()
                .filter(MediaFileFilter.PHOTO)
                .mediaFileIndex(1)
                .count(-1)
                .build();
        manager.pullMediaFileListFromCamera(param, new CommonCallbacks.CompletionCallback() {
            @Override
            public void onSuccess() {
                List<Map<String, Object>> result = new ArrayList<>();
                filesById.clear();
                List<MediaFile> files = manager.getMediaFileListData().getData();
                if (files != null) {
                    for (MediaFile file : files) {
                        String id = file.getDirIndex() + "-" + file.getFileIndex();
                        filesById.put(id, file);
                        Map<String, Object> entry = new HashMap<>();
                        entry.put("id", id);
                        entry.put("name", file.getFileName());
                        entry.put("folderIndex", file.getDirIndex());
                        entry.put("sizeBytes", file.getFileSize());
                        entry.put("takenAtMillis", toEpochMillis(file.getDate()));
                        result.add(entry);
                    }
                }
                callback.onPhotos(result);
            }

            @Override
            public void onFailure(IDJIError error) {
                callback.onError(describe(error));
            }
        });
    }

    /**
     * Copies one original photo to {@code target}. Written to "name.part" first and renamed only
     * when the size matches, so a broken download never looks like a finished photo. A partial
     * file is continued from where it stopped.
     */
    public void download(String photoId, final File target, final DownloadCallback callback) {
        final MediaFile file = filesById.get(photoId);
        if (file == null) {
            callback.onError("Unknown photo: " + photoId + " (list the photos first)");
            return;
        }
        final File part = new File(target.getParentFile(), target.getName() + ".part");
        if (part.length() > file.getFileSize()) {
            part.delete();
        }
        final long offset = part.length();
        final FileOutputStream output;
        try {
            target.getParentFile().mkdirs();
            output = new FileOutputStream(part, true);
        } catch (IOException e) {
            callback.onError("Cannot write " + part + ": " + e.getMessage());
            return;
        }
        file.pullOriginalMediaFileFromCamera(offset, new MediaFileDownloadListener() {
            private boolean failed;

            @Override
            public void onStart() {
            }

            @Override
            public void onProgress(long total, long current) {
                callback.onProgress(offset + current, offset + total);
            }

            @Override
            public void onRealtimeDataUpdate(byte[] data, long position) {
                // DJI's sample appends in callback order; position is not a stable file offset.
                if (failed) {
                    return;
                }
                try {
                    output.write(data);
                } catch (IOException e) {
                    failed = true;
                    close();
                    callback.onError("Write failed: " + e.getMessage());
                }
            }

            @Override
            public void onFinish() {
                if (failed) {
                    return;
                }
                try {
                    output.getFD().sync();
                } catch (IOException ignored) {
                    // The size check below decides.
                }
                close();
                if (part.length() != file.getFileSize()) {
                    callback.onError("Downloaded " + part.length() + " bytes, expected " + file.getFileSize());
                    return;
                }
                if (target.exists() && !target.delete()) {
                    callback.onError("Cannot replace " + target);
                    return;
                }
                if (!part.renameTo(target)) {
                    callback.onError("Cannot finish " + target);
                    return;
                }
                callback.onDone(target);
            }

            @Override
            public void onFailure(IDJIError error) {
                failed = true;
                close();
                callback.onError(describe(error));
            }

            private void close() {
                try {
                    output.close();
                } catch (IOException ignored) {
                    // Nothing more to do with a stream that will not close.
                }
            }
        });
    }

    /**
     * Deletes photos from the drone's card. The app calls this only for photos that are on the
     * controller with a matching checksum ("move from drone").
     */
    public void delete(List<String> photoIds, final DoneCallback callback) {
        List<MediaFile> files = new ArrayList<>();
        for (String id : photoIds) {
            MediaFile file = filesById.get(id);
            if (file != null) {
                files.add(file);
            }
        }
        if (files.isEmpty()) {
            callback.onDone();
            return;
        }
        manager.deleteMediaFiles(files, new CommonCallbacks.CompletionCallback() {
            @Override
            public void onSuccess() {
                callback.onDone();
            }

            @Override
            public void onFailure(IDJIError error) {
                callback.onError(describe(error));
            }
        });
    }

    private static long toEpochMillis(DateTime date) {
        if (date == null) {
            return 0L;
        }
        Calendar calendar = Calendar.getInstance();
        calendar.set(Calendar.YEAR, date.getYear());
        calendar.set(Calendar.MONTH, date.getMonth() - 1);
        calendar.set(Calendar.DAY_OF_MONTH, date.getDay());
        calendar.set(Calendar.HOUR_OF_DAY, date.getHour());
        calendar.set(Calendar.MINUTE, date.getMinute());
        calendar.set(Calendar.SECOND, date.getSecond());
        calendar.set(Calendar.MILLISECOND, 0);
        return calendar.getTimeInMillis();
    }

    private static String describe(IDJIError error) {
        return error == null ? "Unknown DJI error" : error.errorCode() + ": " + error.description();
    }
}
