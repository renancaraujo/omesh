// A contact sheet of every example in each of its states, for looking them
// over. Open the app with `?sheet=1&page=0`, or `?sheet=clipart&page=0` for
// the ones kept in `lib/clipart`. A cell crops its example the way a tile of
// the gallery does; add `&full=1` to see all of each one instead.

import 'package:example/clipart/clipart.dart';
import 'package:example/gallery/catalog.dart';
import 'package:example/gallery/entry.dart';
import 'package:example/gallery/gallery_page.dart';
import 'package:flutter/widgets.dart';

class _Cell {
  const _Cell(this.entry, this.frame, this.label);

  final GalleryEntry entry;
  final Frame frame;
  final String label;
}

List<_Cell> _cells(String? only, {required bool clipart}) {
  final cells = <_Cell>[];
  for (final e in clipart ? clipartEntries : catalogOrder) {
    if (only != null && !e.name.toLowerCase().contains(only)) continue;
    switch (e.mode) {
      case Mode.still:
        cells.add(_Cell(e, const Frame(), e.name));
      case Mode.animated:
        for (final t in const [0.0, 1.3, 4.2, 7.9]) {
          cells.add(_Cell(e, Frame(t: t), '${e.name} t=$t'));
        }
      case Mode.interactive:
        cells
          ..add(_Cell(e, const Frame(), '${e.name} rest'))
          ..add(
            _Cell(
              e,
              const Frame(pointer: Offset(0.2, 0.25)),
              '${e.name} p=top-left',
            ),
          )
          ..add(
            _Cell(
              e,
              const Frame(pointer: Offset(0.85, 0.7)),
              '${e.name} p=low-right',
            ),
          )
          ..add(
            _Cell(
              e,
              const Frame(pointer: Offset(0.5, 0.98)),
              '${e.name} p=bottom',
            ),
          );
    }
  }
  return cells;
}

/// The example of a cell: cropped to fill the cell, the way a tile of the
/// gallery shows it, or when [full] all of it, with bars on the short side.
class _Picture extends StatelessWidget {
  const _Picture(this.cell, {required this.full});

  final _Cell cell;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final entry = cell.entry;
    final stage = MeshStage(entry: entry, frame: cell.frame);
    // Clipped either way, because a mesh can reach past its own edges.
    return full
        ? Center(
            child: AspectRatio(
              aspectRatio: entry.aspect,
              child: ClipRect(child: stage),
            ),
          )
        : ClipRect(child: CoverBox(aspect: entry.aspect, child: stage));
  }
}

class SheetApp extends StatelessWidget {
  const SheetApp({super.key});

  @override
  Widget build(BuildContext context) {
    final query = Uri.base.queryParameters;
    final page = int.tryParse(query['page'] ?? '') ?? 0;
    final columns = int.tryParse(query['cols'] ?? '') ?? 4;
    final rows = int.tryParse(query['rows'] ?? '') ?? 6;
    final clipart = query['sheet'] == 'clipart';
    final full = query['full'] == '1';
    final cells = _cells(query['only']?.toLowerCase(), clipart: clipart);
    final per = columns * rows;
    final total = clipart ? clipartEntries.length : galleryEntries.length;
    final shown = cells.skip(page * per).take(per).toList();

    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xff000000),
        child: DefaultTextStyle(
          style: const TextStyle(color: Color(0xffffffff), fontSize: 11),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = constraints.maxWidth / columns;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ' page $page of ${(cells.length / per).ceil()} · '
                    '$total examples · ${cells.length} cells',
                  ),
                  Wrap(
                    children: [
                      for (final cell in shown)
                        SizedBox(
                          width: side,
                          height: side + 16,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: _Picture(cell, full: full),
                                ),
                              ),
                              SizedBox(
                                height: 14,
                                child: Text(
                                  ' ${cell.label}',
                                  maxLines: 1,
                                  overflow: TextOverflow.clip,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
