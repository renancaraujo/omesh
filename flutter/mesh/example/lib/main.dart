import 'dart:ui';

import 'package:example/example_step.dart';
import 'package:example/examples/advanced.dart';
import 'package:example/examples/basic.dart';
import 'package:example/examples/custom_animation.dart';
import 'package:example/examples/dither.dart';
import 'package:example/examples/grain.dart';
import 'package:example/examples/instrinsic_animation.dart';
import 'package:example/examples/masking.dart';
import 'package:example/examples/recap.dart';
import 'package:example/gallery/gallery_page.dart';
import 'package:example/gallery/sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mix/mix.dart';
import 'package:syntax_highlight/syntax_highlight.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  if (Uri.base.queryParameters.containsKey('sheet')) {
    runApp(const SheetApp());
    return;
  }
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: Main(), backgroundColor: Colors.black),
    ),
  );
}

enum Example {
  basic(
    view: BasicUsage(),
    title: 'Basic Usage',
    description: 'A simple usage of a 3x3 mesh with colors in each vertex',
    code: BasicUsage.code,
  ),
  advanced(
    view: AdvancedUsage(),
    title: 'Advanced usage',
    description: '''
More advanced example with different colors in each vertex, bezier vertices and color inference''',
    code: AdvancedUsage.code,
  ),
  intrinsicAnimation(
    view: InstrinsicAnimation(),
    title: 'Intrinsic animation',
    description: 'An example to illustrate animation on state change',
    code: InstrinsicAnimation.code,
  ),
  customAnimation(
    view: CustomAnimation(),
    title: 'Custom animation',
    description: '''
An example to illustrate animation from an animation controller.''',
    code: CustomAnimation.code,
  ),
  masking(
    view: MaskingUsage(),
    title: 'Masking Usage',
    description: 'A simple example how to apply WidgetMask to OMeshGradient',
    code: MaskingUsage.code,
  ),
  dither(
    view: DitherUsage(),
    title: 'Dither',
    description: '''
Often, banding can occur in slow, dark gradients due to the limited color depth of 8-bit colors. Dither is a way to reduce this banding by adding a small amount of noise to the gradient.
Dither is on by default, adding plus or minus one color step before colors are rounded to 8 bits. It should be invisible at normal brightness.
To opt out of dithering, set dither: false.
Drag across the image to compare dither off (left) and on (right). On Impeller, dither removes banding on opaque meshes but not on translucent ones.''',
    code: DitherUsage.code,
  ),
  grain(
    view: GrainUsage(),
    title: 'Grain',
    description: '''
Film grain and scatter with OMeshGrain. amount adds visible grain, weighted by brightness. scatter moves each pixel's color lookup by a small random offset, for a sandy edge between colors.''',
    code: GrainUsage.code,
  ),
  recap(
    view: RecapUsage(),
    title: 'Recap card',
    description: RecapUsage.description,
    code: RecapUsage.code,
  ),
  ;

  const Example({
    required this.title,
    required this.view,
    required this.description,
    required this.code,
    this.steps = const [],
  });

  final String title;
  final Widget view;
  final String description;
  final String code;

  /// How the example is built, one step at a time.
  final List<ExampleStep> steps;
}

class Main extends StatefulWidget {
  const Main({
    super.key,
  });

  @override
  State<Main> createState() => _MainState();
}

class _MainState extends State<Main> {
  Example exampleScreen = Example.values.first;
  bool showGallery = false;

  @override
  Widget build(BuildContext context) {
    return Box(
      style: BoxStyler().color(Colors.black),
      child: Stack(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 100),
            child: showGallery
                ? const GalleryPage(key: ValueKey('gallery'))
                : ExampleView(
                    key: ValueKey(exampleScreen),
                    example: exampleScreen,
                  ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Center(
              child: Box(
                style: BoxStyler()
                    .alignment(Alignment.center)
                    .width(145)
                    .maxHeight(324)
                    .borderRadius(
                      BorderRadiusGeometryMix.right(const Radius.circular(16)),
                    )
                    .padding(EdgeInsetsGeometryMix.all(8))
                    .border(
                      BorderMix.all(
                        BorderSideMix(
                          color: Colors.white.withAlpha((255 * 0.2).floor()),
                          width: 1,
                          style: BorderStyle.solid,
                          strokeAlign: 2,
                        ),
                      ),
                    )
                    .gradient(
                      LinearGradientMix(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: const [Colors.black, Colors.transparent],
                      ),
                    )
                    .clipBehavior(Clip.hardEdge),
                child: Stack(
                  children: [
                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: const SizedBox.expand(),
                    ),
                    Center(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final i in Example.values)
                            MenuButton(
                              title: i.title,
                              selected: !showGallery && exampleScreen == i,
                              onPress: () => setState(() {
                                exampleScreen = i;
                                showGallery = false;
                              }),
                            ),
                          MenuButton(
                            title: 'Gallery',
                            selected: showGallery,
                            onPress: () => setState(() {
                              showGallery = true;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MenuButton extends StatelessWidget {
  const MenuButton({
    required this.title,
    required this.onPress,
    required this.selected,
    super.key,
  });

  final String title;
  final VoidCallback onPress;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return PressableBox(
      style: BoxStyler()
          .padding(EdgeInsetsGeometryMix.symmetric(vertical: 4, horizontal: 8))
          .width(double.infinity)
          .margin(EdgeInsetsGeometryMix.vertical(2))
          .borderRadius(BorderRadiusGeometryMix.circular(12))
          .scale(1)
          .color(
            selected
                ? Colors.white.withAlpha((255 * 0.1).floor())
                : Colors.transparent,
          )
          .onHovered(
            BoxStyler().color(Colors.white.withAlpha((255 * 0.4).floor())),
          )
          .onPressed(BoxStyler().scale(0.95))
          .animate(AnimationConfig.linear(const Duration(milliseconds: 100))),
      onPress: onPress,
      child: StyledText(
        title,
        style: TextStyler()
            .color(Colors.white)
            .fontSize(12)
            .fontWeight(FontWeight.w400),
      ),
    );
  }
}

/// The rounded outline around a view or a block of code.
final BoxStyler _outline =
    BoxStyler().borderRadius(BorderRadiusGeometryMix.circular(12)).border(
          BorderMix.all(
            BorderSideMix(
              color: Colors.white.withAlpha((255 * 0.6).floor()),
              width: 1,
              style: BorderStyle.solid,
              strokeAlign: -1,
            ),
          ),
        );

class ExampleView extends StatelessWidget {
  const ExampleView({
    required this.example,
    super.key,
  });

  final Example example;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Box(
        style: BoxStyler()
            .alignment(Alignment.topCenter)
            .maxWidth(800)
            .padding(EdgeInsetsGeometryMix.all(10)),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Box(
                    style: BoxStyler().padding(
                      EdgeInsetsGeometryMix.fromLTRB(10, 20, 10, 0),
                    ),
                    child: StyledText(
                      "O'Mesh Flutter examples",
                      style: TextStyler()
                          .color(Colors.white.withAlpha((255 * 0.7).floor()))
                          .fontSize(16)
                          .fontWeight(FontWeight.w300),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PressableBox(
                    style: BoxStyler().padding(
                      EdgeInsetsGeometryMix.fromLTRB(10, 20, 10, 0),
                    ),
                    onPress: () async {
                      await launchUrl(
                        Uri.parse('https://github.com/renancaraujo/omesh'),
                      );
                    },
                    child: StyledText(
                      'Open in Github',
                      style: TextStyler()
                          .color(Colors.white.withAlpha((255 * 0.7).floor()))
                          .fontSize(16)
                          .fontWeight(FontWeight.w300)
                          .onHovered(TextStyler().color(Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PressableBox(
                    style: BoxStyler().padding(
                      EdgeInsetsGeometryMix.fromLTRB(10, 20, 10, 0),
                    ),
                    onPress: () async {
                      await launchUrl(
                        Uri.parse('https://omesh-playground.renan.gg/'),
                      );
                    },
                    child: StyledText(
                      'Open playground',
                      style: TextStyler()
                          .color(Colors.white.withAlpha((255 * 0.7).floor()))
                          .fontSize(16)
                          .fontWeight(FontWeight.w300)
                          .onHovered(TextStyler().color(Colors.white)),
                    ),
                  ),
                ],
              ),
              Box(
                style: BoxStyler().padding(
                  EdgeInsetsGeometryMix.fromLTRB(10, 0, 10, 30),
                ),
                child: StyledText(
                  example.title,
                  style: TextStyler()
                      .color(Colors.white)
                      .fontSize(42)
                      .fontWeight(FontWeight.w800),
                ),
              ),
              Box(
                style: _outline.clipBehavior(Clip.antiAlias),
                child: PausedOutOfView(child: example.view),
              ),
              Box(
                style: BoxStyler().padding(
                  EdgeInsetsGeometryMix.fromLTRB(10, 20, 10, 0),
                ),
                child: StyledText(
                  example.description,
                  style: TextStyler()
                      .color(Colors.white.withAlpha((255 * 0.9).floor()))
                      .fontSize(16)
                      .fontWeight(FontWeight.w300),
                ),
              ),
              for (final (index, step) in example.steps.indexed)
                ExampleStepView(number: index + 1, step: step),
              Box(
                style: BoxStyler()
                    .margin(EdgeInsetsGeometryMix.vertical(20))
                    .padding(EdgeInsetsGeometryMix.fromLTRB(10, 20, 10, 0)),
                child: StyledText(
                  'Code:',
                  style: TextStyler()
                      .color(Colors.white.withAlpha((255 * 0.9).floor()))
                      .fontSize(16)
                      .fontWeight(FontWeight.w300),
                ),
              ),
              Box(
                style: _outline.padding(
                  EdgeInsetsGeometryMix.symmetric(vertical: 32, horizontal: 22),
                ),
                child: CodeBlock(
                  code: example.code,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One step of an example's walkthrough: what it does, how it looks and the
/// code for it.
class ExampleStepView extends StatelessWidget {
  const ExampleStepView({
    required this.number,
    required this.step,
    super.key,
  });

  final int number;
  final ExampleStep step;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Box(
          style: BoxStyler().padding(
            EdgeInsetsGeometryMix.fromLTRB(10, 50, 10, 10),
          ),
          child: StyledText(
            '$number. ${step.title}',
            style: TextStyler()
                .color(Colors.white)
                .fontSize(24)
                .fontWeight(FontWeight.w800),
          ),
        ),
        Box(
          style: BoxStyler().padding(
            EdgeInsetsGeometryMix.fromLTRB(10, 0, 10, 20),
          ),
          child: StyledText(
            step.text,
            style: TextStyler()
                .color(Colors.white.withAlpha((255 * 0.9).floor()))
                .fontSize(16)
                .fontWeight(FontWeight.w300),
          ),
        ),
        Box(
          style: _outline.clipBehavior(Clip.antiAlias),
          child: PausedOutOfView(child: step.view),
        ),
        Box(
          style: _outline.margin(EdgeInsetsGeometryMix.only(top: 20)).padding(
                EdgeInsetsGeometryMix.symmetric(vertical: 16, horizontal: 22),
              ),
          child: CodeBlock(code: step.code),
        ),
      ],
    );
  }
}

/// Stops the animations of [child] while it is scrolled out of view.
class PausedOutOfView extends StatefulWidget {
  const PausedOutOfView({required this.child, super.key});

  final Widget child;

  @override
  State<PausedOutOfView> createState() => _PausedOutOfViewState();
}

class _PausedOutOfViewState extends State<PausedOutOfView> {
  ScrollPosition? position;
  bool inView = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The size of the window decides how much of the page is in view.
    MediaQuery.sizeOf(context);
    final scrolled = Scrollable.of(context).position;
    if (scrolled != position) {
      position?.removeListener(look);
      position = scrolled..addListener(look);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => look());
  }

  @override
  void dispose() {
    position?.removeListener(look);
    super.dispose();
  }

  void look() {
    if (!mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    final page =
        Scrollable.of(context).context.findRenderObject()! as RenderBox;
    final top = box.localToGlobal(Offset.zero, ancestor: page).dy;
    final nowInView = top < page.size.height && top + box.size.height > 0;
    if (nowInView != inView) setState(() => inView = nowInView);
  }

  @override
  Widget build(BuildContext context) {
    return TickerMode(enabled: inView, child: widget.child);
  }
}

class CodeBlock extends StatefulWidget {
  const CodeBlock({required this.code, super.key});

  final String code;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  static final Future<HighlighterTheme> theme = (() async {
    await Highlighter.initialize(['dart']);
    return await HighlighterTheme.loadDarkTheme();
  })();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<HighlighterTheme>(
      future: theme,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          final hl = Highlighter(
            language: 'dart',
            theme: snapshot.data!,
          );
          final highlightedCode = hl.highlight(widget.code);
          return SelectionArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text.rich(highlightedCode),
            ),
          );
        }
        return const SizedBox();
      },
    );
  }
}
