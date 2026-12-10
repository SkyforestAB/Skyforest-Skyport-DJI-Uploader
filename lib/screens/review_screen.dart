import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/map_view.dart';

/// Step 3: tick and untick photos, in the list or by drawing a polygon on the map, then send.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

enum _DrawMode { none, deselect, select }

class _ReviewScreenState extends State<ReviewScreen> {
  _DrawMode _mode = _DrawMode.none;
  final List<Pt> _drawn = [];

  void _setMode(_DrawMode mode) {
    setState(() {
      _mode = _mode == mode ? _DrawMode.none : mode;
      _drawn.clear();
    });
  }

  void _apply() {
    final changed = widget.state.applyDrawnPolygon(List.of(_drawn), select: _mode == _DrawMode.select);
    final verb = _mode == _DrawMode.select ? 'valda' : 'bortvalda';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$changed bilder $verb med ritad polygon')));
    setState(_drawn.clear);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final photos = state.fetched.values.toList()..sort((a, b) => a.takenAt.compareTo(b.takenAt));
    final polygons = (state.data?.polygons ?? const <FlightPolygon>[]).where((p) => state.selectedPolygonIds.contains(p.id)).toList();
    final drawing = _mode != _DrawMode.none;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text('Granska bilder', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  _ModeButton(label: 'Rita: välj bort', active: _mode == _DrawMode.deselect, onTap: () => _setMode(_DrawMode.deselect)),
                  _ModeButton(label: 'Rita: välj', active: _mode == _DrawMode.select, onTap: () => _setMode(_DrawMode.select)),
                  if (drawing) ...[
                    OutlinedButton(
                      onPressed: _drawn.isEmpty ? null : () => setState(_drawn.removeLast),
                      child: const Text('Ångra punkt'),
                    ),
                    FilledButton(onPressed: _drawn.length >= 3 ? _apply : null, child: const Text('Använd polygon')),
                  ],
                ],
              ),
              if (drawing)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Tryck på kartan för att sätta hörn. Minst tre hörn.', style: TextStyle(color: AppColors.inkSoft)),
                ),
              const SizedBox(height: 12),
              Expanded(
                child: MapView(
                  polygons: polygons,
                  selectedPolygonIds: state.selectedPolygonIds,
                  photos: photos,
                  selectedPhotoIds: state.selected,
                  drawn: _drawn,
                  drawnSelects: _mode == _DrawMode.select,
                  onTapPoint: drawing ? (p) => setState(() => _drawn.add(p)) : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${state.selected.length} av ${photos.length} bilder följer med',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${photos.length - state.selected.length} bortvalda · ${formatBytes(state.selectedBytes)}',
                      style: const TextStyle(color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                        child: Row(
                          children: [
                            const Expanded(child: Text('Bildlista', style: TextStyle(fontWeight: FontWeight.w600))),
                            TextButton(onPressed: () => state.selectAll(true), child: const Text('Välj alla')),
                            TextButton(onPressed: () => state.selectAll(false), child: const Text('Välj inga')),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.line),
                      Expanded(
                        child: ListView.builder(
                          itemCount: photos.length,
                          itemBuilder: (context, i) {
                            final photo = photos[i];
                            final on = state.selected.contains(photo.id);
                            return CheckboxListTile(
                              value: on,
                              onChanged: (_) => state.togglePhoto(photo.id),
                              controlAffinity: ListTileControlAffinity.leading,
                              tileColor: on ? null : AppColors.dangerGround,
                              title: Text(photo.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                on ? '${formatClock(photo.takenAt)} · ${photo.folder}' : '${formatClock(photo.takenAt)} · bortvald',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: state.selected.isEmpty ? null : state.submit,
                child: const Text('Skicka till Skyport'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return active ? FilledButton(onPressed: onTap, child: Text(label)) : OutlinedButton(onPressed: onTap, child: Text(label));
  }
}
