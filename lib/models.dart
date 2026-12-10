/// Plain data of the app. No Flutter imports, so the rules built on it can be unit-tested.
library;

/// A point in map space. The mock data uses 0..1 on both axes; real data will be lon/lat.
class Pt {
  const Pt(this.x, this.y);
  final double x;
  final double y;
}

/// One photo on a source (the drone's card, or external media in the controller).
class Photo {
  const Photo({
    required this.id,
    required this.name,
    required this.folder,
    required this.sizeBytes,
    required this.takenAt,
    required this.position,
  });

  /// Unique on the source: `folder/name`. DJI starts a new folder when one is full, and file
  /// names can repeat between folders, so the name alone is never an id.
  final String id;
  final String name;

  /// The source's own sub-folder, kept as it is on the controller and in the archive.
  final String folder;
  final int sizeBytes;
  final DateTime takenAt;
  final Pt position;
}

/// A flight polygon of a Mission Map, synced from Skyport.
class FlightPolygon {
  const FlightPolygon({
    required this.id,
    required this.areaHa,
    required this.outline,
    required this.note,
    this.uploaded = false,
  });

  /// The SF number shown to the pilot.
  final String id;
  final double areaHa;
  final List<Pt> outline;
  final String note;
  final bool uploaded;
}

enum PhotoSourceKind { droneRadioLink, externalMedia }

enum JobStage { waiting, packing, uploading, confirmed, paused, failed }

/// One upload to Skyport, and the frozen list of files that belong to it.
///
/// The file list is fixed when the job is created. Clean-up only ever looks at this list, so
/// photos of flights flown later can never be deleted by an older upload (see cleanup_rules.dart).
class UploadJob {
  UploadJob({
    required this.id,
    required this.missionName,
    required this.polygonIds,
    required this.recipeName,
    required Set<String> includedPhotoIds,
    required Set<String> excludedPhotoIds,
    required this.totalBytes,
    required this.createdAt,
    this.stage = JobStage.waiting,
    this.sentBytes = 0,
    this.bytesPerSecond = 0,
    this.confirmedAt,
  })  : includedPhotoIds = Set.unmodifiable(includedPhotoIds),
        excludedPhotoIds = Set.unmodifiable(excludedPhotoIds);

  final String id;
  final String missionName;
  final List<String> polygonIds;
  final String recipeName;

  /// Photos packed into the archive.
  final Set<String> includedPhotoIds;

  /// Photos fetched for this upload but deselected in the review.
  final Set<String> excludedPhotoIds;
  final int totalBytes;
  final DateTime createdAt;

  JobStage stage;
  int sentBytes;
  double bytesPerSecond;

  /// Set only when Skyport has confirmed that the checksum matches.
  DateTime? confirmedAt;

  bool get isConfirmed => stage == JobStage.confirmed;
  bool get isUnfinished => !isConfirmed;
  double get progress => totalBytes == 0 ? 0 : sentBytes / totalBytes;
}

/// The Auto Uploader guide and the Settings page edit this.
class UploaderSettings {
  bool autoUploader = false;

  /// Fetch only photos inside the flown polygons (plus [marginMeters]); false = everything.
  bool onlyInsidePolygons = true;
  int marginMeters = 20;

  /// Wi-Fi networks uploads may use; true = ticked.
  final Map<String, bool> wifiNetworks = {
    'Skyforest-Bergsjö': true,
    'Skyforest-Sundsvall': true,
    'Hotell-Gäst': false,
  };

  /// The controller must have been on a ticked network, without a break, for this long before
  /// an automatic upload starts.
  int stableMinutes = 2;
  bool allowMobileData = false;

  /// Delete photos from the drone's card once they are on the controller and the checksum matches.
  bool moveFromDrone = true;

  /// Delete an upload's photos from the controller once Skyport has confirmed the checksum.
  bool deleteAfterUpload = true;

  /// Also delete the photos deselected in that same upload.
  bool deleteExcluded = false;
}
