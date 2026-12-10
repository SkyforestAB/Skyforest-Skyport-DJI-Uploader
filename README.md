# Skyforest Skyport DJI Uploader

An app for the DJI RC Plus 2 that copies a flight's original photos from the drone (or from a
card in the controller) and sends them to Skyforest Skyport.

- What it does and the rules it follows: [docs/SPEC.md](docs/SPEC.md)
- The DJI layer in Java: [dji_bridge/](dji_bridge/README.md)

## Status

**First version of the screens, on test data. Written without Flutter at hand: it has not been
built, run or tested. Expect errors on the first run.**

| Part | State |
| --- | --- |
| Screens (login, choose flight, fetch, review, queue, settings, Auto Uploader guide) | Written, not run |
| Deletion rules and their tests | Written, tests not run |
| Photos, missions, upload | Test data only (`FakePhotoSource`, `FakeSkyportApi`) |
| Skyport login, sync and upload | Not written |
| Packing the .7z archive | Not written |
| Staying signed in between starts | Not written |
| DJI layer (Java) | Written, outside the build, never built |
| Android project files | Not in the repo - created by the first command below |

## Run it on a computer

Flutter must be installed. In the repo folder:

```
flutter create --platforms=android,windows --org se.skyforest --project-name skyport_dji_uploader .
flutter pub get
flutter test
flutter run -d windows
```

The first command adds the Android and Windows project files around the code that is here. If
it also adds `test/widget_test.dart` (a sample test for another app), delete that file.

Log in with any e-mail and password. Under **Inställningar → Testläge** there are switches for
what the controller would report: connection, drone, external media, and minutes on Wi-Fi.

## Layout

```
lib/
  main.dart               app and shell (top bar + page)
  app_state.dart          everything the screens show and do
  models.dart             photo, polygon, upload, settings
  cleanup_rules.dart      which photos may be deleted, and when
  geometry.dart           point in polygon
  theme.dart              colours, sizes, shared panel and number formats
  services/               where photos come from, and Skyport (interfaces + test data)
  screens/                one file per screen
  widgets/                top bar, stand-in map
test/                     tests of the deletion rules
dji_bridge/               Java against DJI's Mobile SDK v5 (not part of the build yet)
docs/SPEC.md              decisions and open questions
```
