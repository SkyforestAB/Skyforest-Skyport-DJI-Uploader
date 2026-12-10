import '../models.dart';

/// Progress of copying photos from a source to the controller.
class FetchProgress {
  const FetchProgress({
    required this.photosDone,
    required this.photoCount,
    required this.bytesDone,
    required this.bytesTotal,
    required this.bytesPerSecond,
    required this.currentName,
    this.finishedPhotoId,
  });

  final int photosDone;
  final int photoCount;
  final int bytesDone;
  final int bytesTotal;
  final double bytesPerSecond;
  final String currentName;

  /// Set on the event that completes a photo: it is on the controller and its checksum matched.
  final String? finishedPhotoId;
}

/// Where photos come from: the drone over the radio link, or external media in the controller
/// (an SD card in the slot, or a card reader on USB).
///
/// The screens only know this interface. On a PC the app runs with [FakePhotoSource]; on the
/// controller the drone implementation talks to DJI's SDK through a platform channel
/// (see dji_bridge/README.md).
abstract class PhotoSource {
  PhotoSourceKind get kind;
  String get label;

  Future<List<Photo>> listPhotos();

  /// Copies [photos] to the controller, one at a time, keeping each photo's sub-folder.
  /// A photo already fetched is not fetched again, so an interrupted fetch can be resumed by
  /// calling this with the photos that are still missing.
  Stream<FetchProgress> fetch(List<Photo> photos);

  /// Deletes photos from the source. Called only for photos that are on the controller with a
  /// matching checksum ("move from drone").
  Future<void> delete(Set<String> photoIds);
}

/// Test data for working on the screens on a PC: two flown polygons, a card split over two DJI
/// folders, and a few photos outside every polygon.
class FakePhotoSource implements PhotoSource {
  FakePhotoSource(this.kind) : _photos = _buildPhotos();

  @override
  final PhotoSourceKind kind;

  final List<Photo> _photos;

  @override
  String get label => kind == PhotoSourceKind.droneRadioLink ? 'Drönaren, via radiolänk' : 'USB-kortläsare';

  /// The radio link is slow; a card in the controller is not. Both are made-up numbers.
  double get _bytesPerSecond => kind == PhotoSourceKind.droneRadioLink ? 2.9e6 : 38e6;

  @override
  Future<List<Photo>> listPhotos() async => List.unmodifiable(_photos);

  @override
  Stream<FetchProgress> fetch(List<Photo> photos) async* {
    final total = photos.fold<int>(0, (sum, p) => sum + p.sizeBytes);
    var done = 0;
    for (var i = 0; i < photos.length; i++) {
      final photo = photos[i];
      // Not real time: a whole flight should take seconds on the PC, not a quarter of an hour.
      await Future<void>.delayed(const Duration(milliseconds: 90));
      done += photo.sizeBytes;
      yield FetchProgress(
        photosDone: i + 1,
        photoCount: photos.length,
        bytesDone: done,
        bytesTotal: total,
        bytesPerSecond: _bytesPerSecond,
        currentName: photo.name,
        finishedPhotoId: photo.id,
      );
    }
  }

  @override
  Future<void> delete(Set<String> photoIds) async {
    _photos.removeWhere((p) => photoIds.contains(p.id));
  }
}

/// The polygons the fake photos were "flown" over. Shared with the fake Skyport data.
const fakePolygons = <FlightPolygon>[
  FlightPolygon(
    id: 'SF-1042',
    areaHa: 6.2,
    outline: [Pt(0.19, 0.14), Pt(0.47, 0.11), Pt(0.51, 0.45), Pt(0.22, 0.50)],
    note: 'Flögs i dag 18:52',
  ),
  FlightPolygon(
    id: 'SF-1043',
    areaHa: 5.8,
    outline: [Pt(0.53, 0.41), Pt(0.82, 0.36), Pt(0.86, 0.71), Pt(0.56, 0.77)],
    note: 'Flögs i dag 19:10',
  ),
  FlightPolygon(
    id: 'SF-1044',
    areaHa: 4.9,
    outline: [Pt(0.14, 0.58), Pt(0.40, 0.55), Pt(0.44, 0.86), Pt(0.18, 0.90)],
    note: 'Inte flugen',
  ),
  FlightPolygon(
    id: 'SF-1039',
    areaHa: 7.4,
    outline: [Pt(0.60, 0.05), Pt(0.90, 0.04), Pt(0.92, 0.28), Pt(0.62, 0.30)],
    note: 'Uppladdad 8 dec',
    uploaded: true,
  ),
];

List<Photo> _buildPhotos() {
  final photos = <Photo>[];
  var number = 1;
  var time = DateTime(2026, 12, 10, 18, 52);

  void add(Pt position) {
    // DJI starts a new folder when one is full; the fake card does it after 40 photos.
    final folder = number <= 40 ? 'DJI_202612101852_001' : 'DJI_202612101852_002';
    final name = 'DJI_${number.toString().padLeft(4, '0')}.JPG';
    photos.add(Photo(
      id: '$folder/$name',
      name: name,
      folder: folder,
      sizeBytes: 10700000 + (number % 7) * 130000,
      takenAt: time,
      position: position,
    ));
    number++;
    time = time.add(const Duration(seconds: 3));
  }

  for (final polygon in fakePolygons.take(2)) {
    final o = polygon.outline;
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 6; col++) {
        final u = 0.1 + 0.8 * col / 5;
        final v = 0.1 + 0.8 * row / 4;
        // Bilinear blend of the four corners: a grid that follows the polygon's shape.
        final top = Pt(o[0].x + (o[1].x - o[0].x) * u, o[0].y + (o[1].y - o[0].y) * u);
        final bottom = Pt(o[3].x + (o[2].x - o[3].x) * u, o[3].y + (o[2].y - o[3].y) * u);
        add(Pt(top.x + (bottom.x - top.x) * v, top.y + (bottom.y - top.y) * v));
      }
    }
    time = time.add(const Duration(minutes: 6));
  }
  // Transit and take-off photos, outside every polygon.
  for (final p in const [Pt(0.08, 0.30), Pt(0.10, 0.40), Pt(0.09, 0.50), Pt(0.50, 0.90), Pt(0.60, 0.92), Pt(0.93, 0.50)]) {
    add(p);
  }
  return photos;
}
