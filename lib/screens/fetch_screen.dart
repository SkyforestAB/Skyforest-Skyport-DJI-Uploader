import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';

/// Step 2: copy the photos to the controller, from the drone over the radio link or from
/// external media (SD card or USB) in the controller.
class FetchScreen extends StatelessWidget {
  const FetchScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final all = state.sourcePhotos;
    final candidates = state.fetchCandidates;
    final allBytes = all.fold<int>(0, (sum, p) => sum + p.sizeBytes);
    final candidateBytes = candidates.fold<int>(0, (sum, p) => sum + p.sizeBytes);
    final progress = state.fetchProgress;
    final external = state.externalMedia;
    final fromDrone = state.sourceKind == PhotoSourceKind.droneRadioLink;
    final sourceReady = fromDrone ? state.droneConnected : external != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Hämta bilder', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const Text('Källa', style: TextStyle(color: AppColors.inkSoft)),
            _SourceButton(
              label: 'Drönaren, via radiolänk',
              active: fromDrone,
              onTap: state.fetching ? null : () => state.setSource(PhotoSourceKind.droneRadioLink),
            ),
            // Enabled only while an SD card or a USB card reader is detected in the controller.
            _SourceButton(
              label: 'Externt media: SD-kort eller USB',
              active: !fromDrone,
              onTap: external == null || state.fetching ? null : () => state.setSource(PhotoSourceKind.externalMedia),
            ),
          ],
        ),
        if (external != null && fromDrone) ...[
          const SizedBox(height: 12),
          Panel(
            color: AppColors.infoGround,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Externt media upptäckt: $external. Bilderna kopieras direkt, utan radiolänk.',
                    style: const TextStyle(color: AppColors.infoInk, fontWeight: FontWeight.w600),
                  ),
                ),
                FilledButton(
                  onPressed: state.fetching ? null : () => state.setSource(PhotoSourceKind.externalMedia),
                  child: const Text('Importera bilder'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Stat(title: fromDrone ? 'På drönarens kort' : 'På externt media', value: '${all.length} bilder', note: formatBytes(allBytes))),
            const SizedBox(width: 16),
            Expanded(
              child: _Stat(
                title: state.settings.onlyInsidePolygons ? 'Inom valda polygoner, +${state.settings.marginMeters} m' : 'Alla bilder hämtas',
                value: '${candidates.length} bilder',
                note: '${formatBytes(candidateBytes)} hämtas · ${all.length - candidates.length} hoppas över',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _Stat(
                title: 'Efter hämtningen',
                value: state.settings.moveFromDrone ? 'Flyttas från källan' : 'Ligger kvar på källan',
                note: state.settings.moveFromDrone ? 'Raderas där när kontrollsumman stämmer' : 'Ändras i inställningarna',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      progress == null
                          ? (sourceReady ? 'Redo att hämta ${candidates.length} bilder' : 'Källan är inte ansluten')
                          : (state.fetching ? 'Hämtar bild ${progress.photosDone} av ${progress.photoCount}' : 'Hämtat ${progress.photosDone} av ${progress.photoCount} bilder'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (progress != null)
                    Text(
                      '${formatSpeed(progress.bytesPerSecond)} · ${formatBytes(progress.bytesDone)} av ${formatBytes(progress.bytesTotal)}',
                      style: const TextStyle(fontSize: 16),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  minHeight: 16,
                  value: progress == null || progress.bytesTotal == 0 ? 0 : progress.bytesDone / progress.bytesTotal,
                  backgroundColor: AppColors.line,
                  color: AppColors.ink,
                ),
              ),
              if (fromDrone) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.warnGround, borderRadius: BorderRadius.circular(8)),
                  child: const Text(
                    'Håll drönaren påslagen och nära kontrollen tills hämtningen är klar.',
                    style: TextStyle(color: AppColors.warnInk, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
        const Spacer(),
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            if (state.settings.autoUploader)
              const Text('Auto Uploader är på: laddas upp när nät finns', style: TextStyle(color: AppColors.okInk, fontWeight: FontWeight.w600)),
            OutlinedButton(onPressed: () => state.goTo(AppPage.flights), child: const Text('Tillbaka')),
            if (state.fetching)
              OutlinedButton(onPressed: state.pauseFetch, child: const Text('Pausa'))
            else
              FilledButton(
                onPressed: sourceReady && candidates.isNotEmpty ? state.startFetch : null,
                child: Text(state.settings.autoUploader ? 'Hämta och ladda upp' : 'Hämta och granska'),
              ),
          ],
        ),
      ],
    );
  }
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return active ? FilledButton(onPressed: onTap ?? () {}, child: Text(label)) : OutlinedButton(onPressed: onTap, child: Text(label));
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.title, required this.value, required this.note});

  final String title;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppColors.inkSoft)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(note, style: const TextStyle(color: AppColors.inkSoft)),
        ],
      ),
    );
  }
}
