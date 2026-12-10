import 'package:flutter/material.dart';

import '../geometry.dart';
import '../models.dart';
import '../theme.dart';

/// A stand-in map: polygons, photo positions and the polygon the pilot is drawing, in the
/// fake data's 0..1 space. The real app replaces this with the offline map; the inputs stay.
class MapView extends StatelessWidget {
  const MapView({
    super.key,
    required this.polygons,
    this.selectedPolygonIds = const {},
    this.photos = const [],
    this.selectedPhotoIds = const {},
    this.drawn = const [],
    this.drawnSelects = false,
    this.onTapPoint,
    this.onTapPolygon,
  });

  final List<FlightPolygon> polygons;
  final Set<String> selectedPolygonIds;
  final List<Photo> photos;
  final Set<String> selectedPhotoIds;

  /// Corners of the polygon being drawn.
  final List<Pt> drawn;

  /// True when the drawn polygon will tick photos, false when it will untick them.
  final bool drawnSelects;
  final ValueChanged<Pt>? onTapPoint;
  final ValueChanged<String>? onTapPolygon;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final p = Pt(details.localPosition.dx / size.width, details.localPosition.dy / size.height);
            if (onTapPoint != null) {
              onTapPoint!(p);
            } else if (onTapPolygon != null) {
              for (final polygon in polygons) {
                if (pointInPolygon(p, polygon.outline)) {
                  onTapPolygon!(polygon.id);
                  break;
                }
              }
            }
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radius),
            child: CustomPaint(
              size: size,
              painter: _MapPainter(
                polygons: polygons,
                selectedPolygonIds: selectedPolygonIds,
                photos: photos,
                selectedPhotoIds: selectedPhotoIds,
                drawn: drawn,
                drawnSelects: drawnSelects,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.polygons,
    required this.selectedPolygonIds,
    required this.photos,
    required this.selectedPhotoIds,
    required this.drawn,
    required this.drawnSelects,
  });

  final List<FlightPolygon> polygons;
  final Set<String> selectedPolygonIds;
  final List<Photo> photos;
  final Set<String> selectedPhotoIds;
  final List<Pt> drawn;
  final bool drawnSelects;

  @override
  void paint(Canvas canvas, Size size) {
    Offset at(Pt p) => Offset(p.x * size.width, p.y * size.height);
    Path pathOf(List<Pt> pts) {
      final path = Path()..moveTo(at(pts.first).dx, at(pts.first).dy);
      for (final p in pts.skip(1)) {
        path.lineTo(at(p).dx, at(p).dy);
      }
      return path..close();
    }

    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mapGround);

    for (final polygon in polygons) {
      final chosen = selectedPolygonIds.contains(polygon.id);
      final ink = polygon.uploaded ? AppColors.ok : (chosen ? AppColors.ink : AppColors.inkSoft);
      final path = pathOf(polygon.outline);
      if (chosen || polygon.uploaded) {
        canvas.drawPath(path, Paint()..color = ink.withAlpha(chosen ? 36 : 44));
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = chosen ? 3 : 1.5
          ..color = ink,
      );
      final label = TextPainter(
        text: TextSpan(text: polygon.id, style: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, at(polygon.outline.first) + const Offset(8, 6));
    }

    for (final photo in photos) {
      final center = at(photo.position);
      if (selectedPhotoIds.contains(photo.id)) {
        canvas.drawCircle(center, 6, Paint()..color = AppColors.info);
      } else {
        // Deselected photos differ in shape of fill, not only in colour.
        canvas.drawCircle(center, 6, Paint()..color = AppColors.surface);
        canvas.drawCircle(
          center,
          6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = AppColors.inkSoft,
        );
      }
    }

    if (drawn.isNotEmpty) {
      final ink = drawnSelects ? AppColors.info : AppColors.brandRed;
      if (drawn.length >= 3) {
        canvas.drawPath(pathOf(drawn), Paint()..color = ink.withAlpha(32));
      }
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = ink;
      for (var i = 0; i < drawn.length - 1; i++) {
        canvas.drawLine(at(drawn[i]), at(drawn[i + 1]), outline);
      }
      if (drawn.length >= 3) canvas.drawLine(at(drawn.last), at(drawn.first), outline);
      for (final p in drawn) {
        canvas.drawCircle(at(p), 9, Paint()..color = AppColors.surface);
        canvas.drawCircle(at(p), 9, outline);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter old) => true;
}
