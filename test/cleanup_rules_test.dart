import 'package:flutter_test/flutter_test.dart';
import 'package:skyport_dji_uploader/cleanup_rules.dart';
import 'package:skyport_dji_uploader/geometry.dart';
import 'package:skyport_dji_uploader/models.dart';

UploadJob job(String id, Set<String> included, Set<String> excluded, {JobStage stage = JobStage.waiting}) => UploadJob(
      id: id,
      missionName: 'Test',
      polygonIds: const ['SF-1'],
      recipeName: 'Ortho',
      includedPhotoIds: included,
      excludedPhotoIds: excluded,
      totalBytes: 100,
      createdAt: DateTime(2026, 12, 10),
      stage: stage,
    );

void main() {
  group('deletableOnController', () {
    test('an upload that is not confirmed deletes nothing', () {
      final a = job('a', {'p1', 'p2'}, {'p3'}, stage: JobStage.uploading);
      expect(deletableOnController(job: a, allJobs: [a], deleteAfterUpload: true, deleteExcluded: true), isEmpty);
    });

    test('a confirmed upload deletes its own photos, and the deselected ones only when asked', () {
      final a = job('a', {'p1', 'p2'}, {'p3'}, stage: JobStage.confirmed);
      expect(deletableOnController(job: a, allJobs: [a], deleteAfterUpload: true, deleteExcluded: false), {'p1', 'p2'});
      expect(deletableOnController(job: a, allJobs: [a], deleteAfterUpload: true, deleteExcluded: true), {'p1', 'p2', 'p3'});
      expect(deletableOnController(job: a, allJobs: [a], deleteAfterUpload: false, deleteExcluded: true), {'p3'});
    });

    test('photos of flights flown after the upload was created are never candidates', () {
      // Yesterday's upload is resumed and confirmed today, after two new flights were fetched.
      final yesterday = job('a', {'p1'}, {'p2'}, stage: JobStage.confirmed);
      final newFlight = job('b', {'n1', 'n2'}, {'n3'});
      final result = deletableOnController(job: yesterday, allJobs: [yesterday, newFlight], deleteAfterUpload: true, deleteExcluded: true);
      expect(result, {'p1', 'p2'});
    });

    test('a photo on the list of another unfinished upload stays', () {
      final a = job('a', {'p1', 'shared'}, {}, stage: JobStage.confirmed);
      final b = job('b', {'shared'}, {}, stage: JobStage.uploading);
      expect(deletableOnController(job: a, allJobs: [a, b], deleteAfterUpload: true, deleteExcluded: true), {'p1'});
      b.stage = JobStage.confirmed;
      expect(deletableOnController(job: a, allJobs: [a, b], deleteAfterUpload: true, deleteExcluded: true), {'p1', 'shared'});
    });
  });

  test('pointInPolygon', () {
    const square = [Pt(0, 0), Pt(1, 0), Pt(1, 1), Pt(0, 1)];
    expect(pointInPolygon(const Pt(0.5, 0.5), square), isTrue);
    expect(pointInPolygon(const Pt(1.5, 0.5), square), isFalse);
    expect(pointInPolygon(const Pt(0.5, 0.5), const [Pt(0, 0), Pt(1, 1)]), isFalse);
  });
}
