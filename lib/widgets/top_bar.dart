import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';

/// Wordmark, the three pages, the Auto Uploader switch, drone and sync state, and Log out.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.state, required this.onAutoUploaderTap});

  final AppState state;
  final VoidCallback onAutoUploaderTap;

  @override
  Widget build(BuildContext context) {
    final onUploadPages = state.page == AppPage.flights || state.page == AppPage.fetch || state.page == AppPage.review;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Wordmark(size: 18),
              const SizedBox(width: 24),
              _Tab(label: 'Ladda upp', active: onUploadPages, onTap: () => state.goTo(AppPage.flights)),
              _Tab(
                label: state.unfinishedJobs == 0 ? 'Kö' : 'Kö (${state.unfinishedJobs})',
                active: state.page == AppPage.queue,
                onTap: () => state.goTo(AppPage.queue),
              ),
              _Tab(label: 'Inställningar', active: state.page == AppPage.settings, onTap: () => state.goTo(AppPage.settings)),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Switching on opens the short guide; switching off is immediate.
              InkWell(
                onTap: () {
                  if (state.settings.autoUploader) {
                    state.settings.autoUploader = false;
                    state.settingsChanged();
                  } else {
                    onAutoUploaderTap();
                  }
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Auto Uploader', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(width: 8),
                    IgnorePointer(child: Switch(value: state.settings.autoUploader, onChanged: (_) {})),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _Chip(
                dot: state.droneConnected ? AppColors.ok : AppColors.lineStrong,
                label: state.droneConnected ? 'Drönare' : 'Ingen drönare',
              ),
              const SizedBox(width: 12),
              SyncButton(state: state),
              const SizedBox(width: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () {
                  final refused = state.logout();
                  if (refused != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(refused)));
                  }
                },
                child: const Text('Logga ut'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The sync button: shows online/offline, when the last sync was, and syncs when tapped.
class SyncButton extends StatelessWidget {
  const SyncButton({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color ink;
    final Color ground;
    final last = state.lastSync == null ? 'aldrig synkad' : formatClock(state.lastSync!);
    if (state.syncing) {
      label = 'Synkar…';
      ink = AppColors.infoInk;
      ground = AppColors.infoGround;
    } else if (state.syncError != null && state.online) {
      label = 'Synkfel · $last';
      ink = AppColors.dangerInk;
      ground = AppColors.dangerGround;
    } else if (!state.online) {
      label = 'Offline · $last';
      ink = AppColors.warnInk;
      ground = AppColors.warnGround;
    } else {
      label = 'Online · $last';
      ink = AppColors.okInk;
      ground = AppColors.okGround;
    }
    return Tooltip(
      message: 'Synka missions, polygoner och recept från Skyport',
      child: Material(
        color: ground,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: state.syncing ? null : state.sync,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sync, size: 18, color: ink),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(color: ink, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "SKYFOREST SKYPORT" with the product name under it. The web apps set it in Audiowide;
/// the font is not bundled yet, so this falls back to the system font in bold.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: Colors.black);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(TextSpan(style: style, children: const [
          TextSpan(text: 'SKYFOREST '),
          TextSpan(text: 'SKYPORT', style: TextStyle(color: AppColors.brandRed)),
        ])),
        Text(
          'DJI UPLOADER',
          style: TextStyle(fontSize: size * 0.62, fontWeight: FontWeight.w600, letterSpacing: 1.4, color: AppColors.inkSoft),
        ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          backgroundColor: active ? AppColors.ink : Colors.transparent,
          foregroundColor: active ? AppColors.surface : AppColors.ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.dot, required this.label});

  final Color dot;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}
