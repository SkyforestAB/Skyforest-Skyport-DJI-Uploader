import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/map_view.dart';

/// Step 1: which Mission Map, recipe and flight polygons the photos belong to.
class FlightsScreen extends StatelessWidget {
  const FlightsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final data = state.data;
    if (data == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Inga missions är synkade än.', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            FilledButton(onPressed: state.sync, child: const Text('Synka nu')),
          ],
        ),
      );
    }
    final chosen = state.selectedPolygonIds.toList()..sort();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Välj flygning', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Kund'),
                child: Text(data.customer, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Mission Map'),
                child: Text(data.missionName),
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Recept'),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: state.recipe,
                    isExpanded: true,
                    isDense: true,
                    items: [for (final r in data.recipes) DropdownMenuItem(value: r, child: Text(r, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) {
                      if (v != null) state.setRecipe(v);
                    },
                  ),
                ),
              ),
              const Spacer(),
              Text(
                chosen.isEmpty ? 'Fri flygning: ingen polygon vald, alla bilder följer med' : '${chosen.length} polygoner valda · ${chosen.join(', ')}',
                style: const TextStyle(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  state.goTo(AppPage.fetch);
                  state.loadSourcePhotos();
                },
                child: const Text('Nästa: hämta bilder'),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Panel(
            padding: EdgeInsets.zero,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: MapView(
                    polygons: data.polygons,
                    selectedPolygonIds: state.selectedPolygonIds,
                    onTapPolygon: state.togglePolygon,
                  ),
                ),
                const VerticalDivider(width: 1, color: AppColors.line),
                Expanded(
                  flex: 2,
                  child: ListView(
                    children: [
                      for (final polygon in data.polygons)
                        CheckboxListTile(
                          value: state.selectedPolygonIds.contains(polygon.id),
                          onChanged: (_) => state.togglePolygon(polygon.id),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            '${polygon.id} · ${polygon.areaHa.toStringAsFixed(1).replaceAll('.', ',')} ha',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(polygon.note),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
