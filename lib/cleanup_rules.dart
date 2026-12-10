import 'models.dart';

/// Which photos may be deleted from the controller now that [job] is done.
///
/// The rules (decided 2026-12-10):
/// - Nothing is deleted unless Skyport has confirmed the checksum of [job]. An interrupted,
///   paused or removed upload deletes nothing.
/// - Only files on the job's own frozen list are candidates. A photo that belongs to no upload
///   (a flight flown later, say) is never touched.
/// - A photo that is also on the list of another upload stays until that one is confirmed too.
/// - Deselected photos go only when the pilot ticked "delete photos that are not uploaded".
Set<String> deletableOnController({
  required UploadJob job,
  required Iterable<UploadJob> allJobs,
  required bool deleteAfterUpload,
  required bool deleteExcluded,
}) {
  if (!job.isConfirmed) return const {};
  final candidates = <String>{
    if (deleteAfterUpload) ...job.includedPhotoIds,
    if (deleteExcluded) ...job.excludedPhotoIds,
  };
  for (final other in allJobs) {
    if (identical(other, job) || other.isConfirmed) continue;
    candidates.removeAll(other.includedPhotoIds);
    candidates.removeAll(other.excludedPhotoIds);
  }
  return candidates;
}
