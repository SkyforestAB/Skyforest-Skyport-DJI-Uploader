# DJI bridge (Java)

`DjiMediaBridge.java` is the layer between the app and DJI's Mobile SDK v5: list the photos on
the drone's card, copy originals to the controller, delete photos from the card.

**Status: written, never built or run.** It sits outside the Android build on purpose. Adding
DJI's SDK changes the Gradle setup, the manifest and the application class, and none of that
can be checked without the SDK and a controller. The app runs on a PC and in an emulator
without it, on test data (`FakePhotoSource`).

It is written against the calls DJI's own samples make (MSDK **5.21.0**):

- `open-pilot-flighttask-sample/.../manager/MediaManager.kt` (list, download)
- `android-sdk-v5-sample/.../pages/MediaFragment.kt` (delete)

## To connect it (to do on a computer with the Android SDK, then on the controller)

1. Register an app key for the package name at developer.dji.com and put it in the manifest.
2. Add DJI's dependencies to `android/app/build.gradle`, the versions DJI's sample uses:
   `com.dji:dji-sdk-v5-aircraft:5.21.0`, `com.dji:dji-sdk-v5-aircraft-provided:5.21.0` (compileOnly),
   `com.dji:dji-sdk-v5-networkImp:5.21.0`.
3. Follow DJI's sample for the application class (`Helper.install` in `attachBaseContext`) and
   for SDK start-up and registration (`MSDKManagerVM.kt` in the sample).
4. Move `DjiMediaBridge.java` to `android/app/src/main/java/se/skyforest/skyport_dji_uploader/dji/`.
5. Write the `MethodChannel` in `MainActivity` that calls `listPhotos`, `download` and `delete`,
   and a `DjiPhotoSource` in `lib/services/` that implements `PhotoSource` on top of it.

## Known gaps

- **No position in the file list.** DJI's list gives name, size, time and index, not where a
  photo was taken. Choosing photos by polygon *before* downloading needs each photo's position
  from somewhere else. Until that is settled the app can group by time, and filter by position
  after the download (or straight from the card when it sits in the controller).
- The accessor names on `MediaFile` and `DateTime` are taken from Kotlin property use in the
  sample (`fileName`, `fileSize`, `fileIndex`, `dirIndex`, `date.year` ...); the Java getters are
  assumed to follow from those.
- Media mode: the sample enables and disables the media manager around some operations
  (`enable` / `disable`). Whether the RC Plus 2 needs that for a plain list and download is not
  checked.
