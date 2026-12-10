import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';

/// The short guide that opens when Auto Uploader is switched on: three choices, then the app
/// fetches, packs and uploads by itself after each flight.
Future<void> showAutoUploaderGuide(BuildContext context, AppState state) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.all(32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: ListenableBuilder(listenable: state, builder: (context, _) => _Guide(state: state)),
      ),
    ),
  );
}

class _Guide extends StatelessWidget {
  const _Guide({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    void change(VoidCallback edit) {
      edit();
      state.settingsChanged();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Använd Auto Uploader', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
            'Tre val, sedan sköter appen resten efter varje flygning: hämtar bilderna, packar dem och laddar upp när det finns nät.',
            style: TextStyle(color: AppColors.inkSoft, fontSize: 16),
          ),
          const SizedBox(height: 18),
          _Step(
            number: '1',
            title: 'Vilka bilder',
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Bara inom flugna polygoner')),
                      ButtonSegment(value: false, label: Text('Alla bilder på kortet')),
                    ],
                    selected: {s.onlyInsidePolygons},
                    onSelectionChanged: (choice) => change(() => s.onlyInsidePolygons = choice.first),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Text('Marginal ${s.marginMeters} m utanför polygonen', style: const TextStyle(color: AppColors.inkSoft)),
              ),
            ],
          ),
          _Step(
            number: '2',
            title: 'Vilket nät',
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text('Wi-Fi som får användas, ett eller flera', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              for (final name in s.wifiNetworks.keys)
                CheckboxListTile(
                  value: s.wifiNetworks[name],
                  onChanged: (v) => change(() => s.wifiNetworks[name] = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(name),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    const Expanded(child: Text('Stabil anslutning innan uppladdning', style: TextStyle(fontWeight: FontWeight.w600))),
                    IconButton.outlined(
                      onPressed: s.stableMinutes > 1 ? () => change(() => s.stableMinutes--) : null,
                      icon: const Icon(Icons.remove),
                      tooltip: 'Kortare tid',
                    ),
                    SizedBox(
                      width: 84,
                      child: Text('${s.stableMinutes} min', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                    IconButton.outlined(
                      onPressed: s.stableMinutes < 30 ? () => change(() => s.stableMinutes++) : null,
                      icon: const Icon(Icons.add),
                      tooltip: 'Längre tid',
                    ),
                  ],
                ),
              ),
            ],
          ),
          _Step(
            number: '3',
            title: 'Efter uppladdning',
            children: [
              CheckboxListTile(
                value: s.moveFromDrone,
                onChanged: (v) => change(() => s.moveFromDrone = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Flytta bilderna från drönaren till kontrollen'),
                subtitle: const Text('Raderas från drönarens kort när de är hämtade och kontrollsumman stämmer.'),
              ),
              CheckboxListTile(
                value: s.deleteAfterUpload,
                onChanged: (v) => change(() => s.deleteAfterUpload = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Radera bilderna från kontrollen efter lyckad uppladdning'),
                subtitle: const Text('Lyckad betyder att Skyport har bekräftat att kontrollsumman stämmer.'),
              ),
              CheckboxListTile(
                value: s.deleteExcluded,
                onChanged: (v) => change(() => s.deleteExcluded = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Ta bort bilder som inte laddas upp'),
                subtitle: const Text('Gäller bara bortvalda bilder i just den uppladdningen. Andra flygningar rörs inte.'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Inte nu')),
              FilledButton(
                onPressed: () {
                  change(() => s.autoUploader = true);
                  Navigator.of(context).pop();
                },
                child: const Text('Slå på Auto Uploader'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.children});

  final String number;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.ink,
                    foregroundColor: AppColors.surface,
                    child: Text(number, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 10),
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}
