import 'dart:async';

import 'package:flutter/foundation.dart';

import 'cleanup_rules.dart';
import 'geometry.dart';
import 'models.dart';
import 'services/photo_source.dart';
import 'services/skyport_api.dart';

enum AppPage { flights, fetch, review, queue, settings }

/// Everything the screens show and do. One instance for the app.
class AppState extends ChangeNotifier {
  AppState({SkyportApi? api}) : _api = api ?? FakeSkyportApi();

  final SkyportApi _api;
  final UploaderSettings settings = UploaderSettings();

  // --- Session, connection and sync -------------------------------------------------------

  SkyportSession? session;
  bool loggingIn = false;
  String? loginError;

  bool online = true;
  bool syncing = false;
  DateTime? lastSync;
  String? syncError;
  SyncData? data;

  /// Minutes the controller has been on a ticked Wi-Fi without a break. Test mode sets it.
  int stableMinutesOnWifi = 5;

  AppPage page = AppPage.flights;
  String? notice;

  // --- Sources ----------------------------------------------------------------------------

  bool droneConnected = true;

  /// What was detected in the controller ("SD-kort", "USB-kortläsare"), or null.
  String? externalMedia;
  PhotoSourceKind sourceKind = PhotoSourceKind.droneRadioLink;
  final Map<PhotoSourceKind, PhotoSource> _sources = {
    PhotoSourceKind.droneRadioLink: FakePhotoSource(PhotoSourceKind.droneRadioLink),
    PhotoSourceKind.externalMedia: FakePhotoSource(PhotoSourceKind.externalMedia),
  };
  PhotoSource get source => _sources[sourceKind]!;

  // --- The flight being prepared ----------------------------------------------------------

  final Set<String> selectedPolygonIds = {'SF-1042', 'SF-1043'};
  String? recipe;

  List<Photo> sourcePhotos = const [];
  bool fetching = false;
  FetchProgress? fetchProgress;
  StreamSubscription<FetchProgress>? _fetchSub;

  /// Photos of the flight being prepared that are on the controller, by id.
  final Map<String, Photo> fetched = {};

  /// Of [fetched], the ones that go into the upload.
  final Set<String> selected = {};

  /// Every photo id stored on the controller, across all flights and uploads.
  final Set<String> onController = {};

  // --- Uploads ----------------------------------------------------------------------------

  final List<UploadJob> jobs = [];
  StreamSubscription<UploadProgress>? _uploadSub;
  UploadJob? _uploading;
  int _jobCounter = 0;

  int get unfinishedJobs => jobs.where((j) => j.isUnfinished).length;

  // ----------------------------------------------------------------------------------------

  Future<void> login(String email, String password) async {
    loggingIn = true;
    loginError = null;
    notifyListeners();
    try {
      session = await _api.login(email, password);
      await sync();
    } on FormatException catch (e) {
      loginError = e.message;
    } catch (e) {
      loginError = 'Inloggningen misslyckades: $e';
    } finally {
      loggingIn = false;
      notifyListeners();
    }
  }

  /// Returns why the pilot cannot log out, or null when it went through.
  String? logout() {
    if (unfinishedJobs > 0) {
      return 'Du kan inte logga ut medan uppladdningar ligger i kön.';
    }
    session = null;
    page = AppPage.flights;
    notifyListeners();
    return null;
  }

  Future<void> sync() async {
    if (!online) {
      syncError = 'Ingen anslutning.';
      notifyListeners();
      return;
    }
    syncing = true;
    syncError = null;
    notifyListeners();
    try {
      data = await _api.sync();
      recipe ??= data!.recipes.first;
      lastSync = DateTime.now();
    } catch (e) {
      syncError = 'Synken misslyckades: $e';
    } finally {
      syncing = false;
      notifyListeners();
    }
    _pumpUploads();
  }

  void goTo(AppPage next) {
    page = next;
    notice = null;
    notifyListeners();
  }

  void togglePolygon(String id) {
    if (!selectedPolygonIds.remove(id)) selectedPolygonIds.add(id);
    notifyListeners();
  }

  void setRecipe(String value) {
    recipe = value;
    notifyListeners();
  }

  void setSource(PhotoSourceKind kind) {
    if (fetching) return;
    sourceKind = kind;
    sourcePhotos = const [];
    notifyListeners();
    loadSourcePhotos();
  }

  Future<void> loadSourcePhotos() async {
    sourcePhotos = await source.listPhotos();
    notifyListeners();
  }

  /// The photos a fetch would copy: inside the chosen polygons, or everything.
  List<Photo> get fetchCandidates {
    if (!settings.onlyInsidePolygons || selectedPolygonIds.isEmpty) return sourcePhotos;
    final outlines = (data?.polygons ?? const <FlightPolygon>[])
        .where((p) => selectedPolygonIds.contains(p.id))
        .map((p) => p.outline)
        .toList();
    // The margin is not applied to the fake map (its coordinates are not metres).
    return sourcePhotos.where((photo) => outlines.any((o) => pointInPolygon(photo.position, o))).toList();
  }

  void startFetch() {
    if (fetching) return;
    final missing = fetchCandidates.where((p) => !fetched.containsKey(p.id)).toList();
    if (missing.isEmpty) {
      _afterFetch();
      return;
    }
    fetching = true;
    notice = null;
    notifyListeners();
    final moved = <String>{};
    _fetchSub = source.fetch(missing).listen(
      (progress) {
        fetchProgress = progress;
        final id = progress.finishedPhotoId;
        if (id != null) {
          final photo = missing.firstWhere((p) => p.id == id);
          fetched[id] = photo;
          selected.add(id);
          onController.add(id);
          moved.add(id);
        }
        notifyListeners();
      },
      onError: (Object error) {
        fetching = false;
        notice = 'Hämtningen avbröts: $error. Färdiga bilder ligger kvar; fortsätt när källan är tillbaka.';
        notifyListeners();
      },
      onDone: () async {
        fetching = false;
        if (settings.moveFromDrone && moved.isNotEmpty) {
          // Only what is on the controller with a matching checksum leaves the source.
          await source.delete(moved);
          sourcePhotos = await source.listPhotos();
        }
        _afterFetch();
      },
    );
  }

  void pauseFetch() {
    _fetchSub?.cancel();
    _fetchSub = null;
    fetching = false;
    notifyListeners();
  }

  void _afterFetch() {
    if (settings.autoUploader) {
      submit();
    } else {
      page = AppPage.review;
      notifyListeners();
    }
  }

  void togglePhoto(String id) {
    if (!selected.remove(id)) selected.add(id);
    notifyListeners();
  }

  void selectAll(bool value) {
    selected.clear();
    if (value) selected.addAll(fetched.keys);
    notifyListeners();
  }

  /// Ticks or unticks every fetched photo inside [outline] (drawn by the pilot on the map).
  int applyDrawnPolygon(List<Pt> outline, {required bool select}) {
    var changed = 0;
    for (final photo in fetched.values) {
      if (!pointInPolygon(photo.position, outline)) continue;
      final did = select ? selected.add(photo.id) : selected.remove(photo.id);
      if (did) changed++;
    }
    notifyListeners();
    return changed;
  }

  int get selectedBytes => fetched.values.where((p) => selected.contains(p.id)).fold(0, (sum, p) => sum + p.sizeBytes);

  /// Freezes the flight's file list into an upload and puts it in the queue.
  void submit() {
    if (fetched.isEmpty || selected.isEmpty) {
      notice = 'Inga bilder är valda.';
      notifyListeners();
      return;
    }
    _jobCounter++;
    jobs.add(UploadJob(
      id: 'job-$_jobCounter',
      missionName: data?.missionName ?? 'Fri flygning',
      polygonIds: selectedPolygonIds.toList()..sort(),
      recipeName: recipe ?? '',
      includedPhotoIds: {...selected},
      excludedPhotoIds: fetched.keys.where((id) => !selected.contains(id)).toSet(),
      totalBytes: selectedBytes,
      createdAt: DateTime.now(),
    ));
    fetched.clear();
    selected.clear();
    fetchProgress = null;
    page = AppPage.queue;
    notifyListeners();
    _pumpUploads();
  }

  // --- Upload queue -----------------------------------------------------------------------

  /// With Auto Uploader on, uploads wait for a ticked Wi-Fi that has been stable long enough.
  bool get _mayUploadNow {
    if (!online || session == null) return false;
    if (!settings.autoUploader) return true;
    return stableMinutesOnWifi >= settings.stableMinutes;
  }

  void _pumpUploads() {
    if (_uploading != null || !_mayUploadNow) return;
    UploadJob? next;
    for (final job in jobs) {
      if (job.stage == JobStage.waiting) {
        next = job;
        break;
      }
    }
    if (next == null) return;
    final job = next;
    _uploading = job;
    job.stage = JobStage.uploading;
    notifyListeners();
    _uploadSub = _api.upload(job).listen(
      (progress) {
        job.sentBytes = progress.sentBytes;
        job.bytesPerSecond = progress.bytesPerSecond;
        if (progress.confirmed) {
          job.stage = JobStage.confirmed;
          job.confirmedAt = DateTime.now();
          _cleanUpAfter(job);
        }
        notifyListeners();
      },
      onError: (Object error) {
        job.stage = JobStage.failed;
        _uploading = null;
        notifyListeners();
      },
      onDone: () {
        _uploading = null;
        _uploadSub = null;
        _pumpUploads();
      },
    );
  }

  void _cleanUpAfter(UploadJob job) {
    final gone = deletableOnController(
      job: job,
      allJobs: jobs,
      deleteAfterUpload: settings.deleteAfterUpload,
      deleteExcluded: settings.deleteExcluded,
    );
    onController.removeAll(gone);
  }

  /// Stops the running upload without losing what was sent; it continues from there later.
  void _interruptUpload({required JobStage to}) {
    final job = _uploading;
    if (job == null) return;
    _uploadSub?.cancel();
    _uploadSub = null;
    _uploading = null;
    job.stage = to;
    job.bytesPerSecond = 0;
  }

  void pauseJob(UploadJob job) {
    if (identical(job, _uploading)) {
      _interruptUpload(to: JobStage.paused);
    } else if (job.stage == JobStage.waiting) {
      job.stage = JobStage.paused;
    }
    notifyListeners();
    _pumpUploads();
  }

  void resumeJob(UploadJob job) {
    if (job.stage == JobStage.paused || job.stage == JobStage.failed) {
      job.stage = JobStage.waiting;
      notifyListeners();
      _pumpUploads();
    }
  }

  /// Takes an upload out of the queue. Its photos stay on the controller: only a confirmed
  /// upload deletes anything.
  void removeJob(UploadJob job) {
    if (identical(job, _uploading)) _interruptUpload(to: JobStage.paused);
    jobs.remove(job);
    notifyListeners();
    _pumpUploads();
  }

  // --- Test mode (Settings): stand-ins for what the controller reports ---------------------

  void setOnline(bool value) {
    online = value;
    if (!value) _interruptUpload(to: JobStage.waiting);
    notifyListeners();
    if (value) _pumpUploads();
  }

  void setStableMinutes(int minutes) {
    stableMinutesOnWifi = minutes;
    notifyListeners();
    _pumpUploads();
  }

  void setDroneConnected(bool value) {
    droneConnected = value;
    notifyListeners();
  }

  void setExternalMedia(String? label) {
    externalMedia = label;
    if (label == null && sourceKind == PhotoSourceKind.externalMedia) {
      sourceKind = PhotoSourceKind.droneRadioLink;
      sourcePhotos = const [];
    }
    notifyListeners();
  }

  /// Call after changing [settings] in place.
  void settingsChanged() {
    notifyListeners();
    _pumpUploads();
  }

  @override
  void dispose() {
    _fetchSub?.cancel();
    _uploadSub?.cancel();
    super.dispose();
  }
}
