import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';

/// The upload queue: packed, uploading (with speed), and confirmed by Skyport's checksum.
class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final open = state.jobs.where((j) => j.isUnfinished).toList();
    final done = state.jobs.where((j) => j.isConfirmed).toList();
    final String status;
    if (!state.online) {
      status = 'Offline: uppladdningarna fortsätter av sig själva när nätet är tillbaka';
    } else if (state.settings.autoUploader && state.stableMinutesOnWifi < state.settings.stableMinutes) {
      status = 'Auto Uploader väntar på stabil anslutning: ${state.stableMinutesOnWifi} av ${state.settings.stableMinutes} min';
    } else {
      status = 'Online: kön laddas upp i tur och ordning';
    }

    return ListView(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 6,
          children: [
            const Text('Uppladdningskö', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            Text(status, style: const TextStyle(color: AppColors.inkSoft)),
          ],
        ),
        const SizedBox(height: 14),
        if (state.jobs.isEmpty)
          const Panel(child: Text('Kön är tom. Hämta bilder under Ladda upp.'))
        else ...[
          for (final job in open) ...[_JobCard(state: state, job: job), const SizedBox(height: 14)],
          if (done.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(top: 6, bottom: 10),
              child: Text('Klara', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            for (final job in done) ...[_JobCard(state: state, job: job), const SizedBox(height: 14)],
          ],
        ],
        const SizedBox(height: 6),
        const Text(
          'Ingenting raderas förrän Skyport har bekräftat att kontrollsumman stämmer. '
          'En avbruten eller borttagen uppladdning raderar inga bilder.',
          style: TextStyle(color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.state, required this.job});

  final AppState state;
  final UploadJob job;

  @override
  Widget build(BuildContext context) {
    final (String label, Color ink, Color ground) = switch (job.stage) {
      JobStage.waiting => ('Väntar', AppColors.inkSoft, AppColors.ground),
      JobStage.packing => ('Packar', AppColors.infoInk, AppColors.infoGround),
      JobStage.uploading => ('Laddar upp', AppColors.infoInk, AppColors.infoGround),
      JobStage.confirmed => ('Bekräftad', AppColors.okInk, AppColors.okGround),
      JobStage.paused => ('Pausad', AppColors.warnInk, AppColors.warnGround),
      JobStage.failed => ('Misslyckades', AppColors.dangerInk, AppColors.dangerGround),
    };
    final kept = job.includedPhotoIds.where(state.onController.contains).length + job.excludedPhotoIds.where(state.onController.contains).length;
    final polygons = job.polygonIds.isEmpty ? 'Fri flygning' : job.polygonIds.join(', ');

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${job.missionName} · $polygons', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(
                      '${job.includedPhotoIds.length} bilder · ${formatBytes(job.totalBytes)} · ${job.recipeName}',
                      style: const TextStyle(color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: ground, borderRadius: BorderRadius.circular(16)),
                child: Text(label, style: TextStyle(color: ink, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 12),
              if (job.stage == JobStage.uploading || job.stage == JobStage.waiting)
                OutlinedButton(onPressed: () => state.pauseJob(job), child: const Text('Pausa')),
              if (job.stage == JobStage.paused || job.stage == JobStage.failed)
                OutlinedButton(onPressed: () => state.resumeJob(job), child: const Text('Fortsätt')),
              if (job.isUnfinished) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.dangerInk),
                  onPressed: () => state.removeJob(job),
                  child: const Text('Ta bort'),
                ),
              ],
            ],
          ),
          if (job.isUnfinished) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(minHeight: 14, value: job.progress, backgroundColor: AppColors.line, color: AppColors.info),
            ),
            const SizedBox(height: 8),
            Text(
              job.stage == JobStage.uploading
                  ? '${formatSpeed(job.bytesPerSecond)} · ${formatBytes(job.sentBytes)} av ${formatBytes(job.totalBytes)}'
                  : '${formatBytes(job.sentBytes)} av ${formatBytes(job.totalBytes)} skickat',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Text(
              'Kontrollsumman stämmer, bekräftad av Skyport ${formatClock(job.confirmedAt ?? job.createdAt)}. '
              '${kept == 0 ? 'Bilderna är rensade från kontrollen.' : '$kept bilder ligger kvar på kontrollen.'}',
              style: const TextStyle(color: AppColors.okInk),
            ),
          ],
        ],
      ),
    );
  }
}
