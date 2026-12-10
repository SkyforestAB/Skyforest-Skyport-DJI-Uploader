import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';

/// Storage, upload and fetch choices, the account, and a test mode that stands in for what the
/// controller reports (connection, drone, external media) while the app runs on a PC.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    void change(VoidCallback edit) {
      edit();
      state.settingsChanged();
    }

    return ListView(
      children: [
        const Text('Inställningar', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        _Section(
          title: 'Hämtning',
          children: [
            _Tick(
              value: s.onlyInsidePolygons,
              title: 'Hämta bara bilder inom valda polygoner',
              note: 'Sparar tid över radiolänken. Marginal ${s.marginMeters} m.',
              onChanged: (v) => change(() => s.onlyInsidePolygons = v),
            ),
            _Tick(
              value: s.moveFromDrone,
              title: 'Flytta bilderna från drönaren till kontrollen',
              note: 'Raderas från drönarens kort när de är hämtade och kontrollsumman stämmer.',
              onChanged: (v) => change(() => s.moveFromDrone = v),
            ),
          ],
        ),
        _Section(
          title: 'Efter uppladdning',
          children: [
            _Tick(
              value: s.deleteAfterUpload,
              title: 'Radera bilderna från kontrollen efter lyckad uppladdning',
              note: 'Lyckad betyder att Skyport har bekräftat att kontrollsumman stämmer.',
              onChanged: (v) => change(() => s.deleteAfterUpload = v),
            ),
            _Tick(
              value: s.deleteExcluded,
              title: 'Ta bort bilder som inte laddas upp',
              note: 'Gäller bara bortvalda bilder i just den uppladdningen. Andra flygningar rörs inte.',
              onChanged: (v) => change(() => s.deleteExcluded = v),
            ),
          ],
        ),
        _Section(
          title: 'Auto Uploader',
          children: [
            _Tick(
              value: s.autoUploader,
              title: 'Använd Auto Uploader',
              note: 'Hämtar, packar och laddar upp utan fler tryck när ett valt nät har varit stabilt.',
              onChanged: (v) => change(() => s.autoUploader = v),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text('Wi-Fi som får användas', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            for (final name in s.wifiNetworks.keys)
              CheckboxListTile(
                value: s.wifiNetworks[name],
                onChanged: (v) => change(() => s.wifiNetworks[name] = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(name),
              ),
            _Stepper(
              label: 'Stabil anslutning innan uppladdning',
              value: '${s.stableMinutes} min',
              onMinus: s.stableMinutes > 1 ? () => change(() => s.stableMinutes--) : null,
              onPlus: s.stableMinutes < 30 ? () => change(() => s.stableMinutes++) : null,
            ),
            _Tick(
              value: s.allowMobileData,
              title: 'Tillåt uppladdning över mobilnät',
              note: 'Av som standard. En flygning kan vara flera gigabyte.',
              onChanged: (v) => change(() => s.allowMobileData = v),
            ),
          ],
        ),
        _Section(
          title: 'Konto och synk',
          children: [
            ListTile(title: const Text('Inloggad som'), trailing: Text(state.session?.email ?? '')),
            ListTile(
              title: const Text('Senast synkad'),
              trailing: Text(state.lastSync == null ? 'aldrig' : formatClock(state.lastSync!)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(onPressed: state.syncing ? null : state.sync, child: const Text('Synka nu')),
              ),
            ),
          ],
        ),
        _Section(
          title: 'Testläge (bara på datorn)',
          children: [
            SwitchListTile(value: state.online, onChanged: state.setOnline, title: const Text('Kontrollen har nät')),
            SwitchListTile(value: state.droneConnected, onChanged: state.setDroneConnected, title: const Text('Drönaren är ansluten')),
            SwitchListTile(
              value: state.externalMedia != null,
              onChanged: (v) => state.setExternalMedia(v ? 'USB-kortläsare' : null),
              title: const Text('Externt media sitter i (USB-kortläsare)'),
            ),
            _Stepper(
              label: 'Minuter på valt Wi-Fi utan avbrott',
              value: '${state.stableMinutesOnWifi} min',
              onMinus: state.stableMinutesOnWifi > 0 ? () => state.setStableMinutes(state.stableMinutesOnWifi - 1) : null,
              onPlus: () => state.setStableMinutes(state.stableMinutesOnWifi + 1),
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Panel(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.value, required this.title, required this.note, required this.onChanged});

  final bool value;
  final String title;
  final String note;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(note),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.onMinus, required this.onPlus});

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          IconButton.outlined(onPressed: onMinus, icon: const Icon(Icons.remove), tooltip: 'Minska'),
          SizedBox(width: 84, child: Text(value, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          IconButton.outlined(onPressed: onPlus, icon: const Icon(Icons.add), tooltip: 'Öka'),
        ],
      ),
    );
  }
}
