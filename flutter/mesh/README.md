# O'Mesh Flutter 🎨

[![License: BSD-3][license_badge]][license_link]
[![pub package][pub_badge]][pub_link]

⚡ Fast and highly customizable animated Mesh Gradients for Flutter applications.

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/preview.png" width="500">

It is not a JPEG 🌭

---

This is a [Flutter Package](https://docs.flutter.dev/packages-and-plugins/using-packages) containing widgets and other utility
classes to render Free-Form mesh gradients.

## What? 🤨

A free-form mesh gradient means that the gradient is not limited to a linear or radial shape but can be defined by a custom mesh of points. Each point in the mesh can have its own color and position. This gives developers the flexibility to create unique and complex visual effects in their Flutter applications. They can be used to enhance the visual appeal of UI elements and backgrounds.

This package brings this capability to Flutter apps.

## Are you using O'Mesh? Let me know.

If there is a chance of you using O'Mesh, do it 😉. If you do, I would love to see it in action. Let me know where and how you are using it via my socials: [Twitter](https://twitter.com/reNotANumber) and [LinkedIn](https://www.linkedin.com/in/renancaraujo/).

## Design your mesh gradient

Designing with code is fun, but with a design tool everything gets easier.

Try the [O'Mesh Flutter playground](https://omesh-playground.renan.gg) and generate flutter code from designs.

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/playground.png" width="500">

## Documentation and resources 📚

The best resources to get the most out of O'Mesh:

- [API Docs](https://pub.dev/documentation/mesh/latest/) on pub.dev;
- [My Twitter](https://twitter.com/reNotANumber) where I post some examples;
- [Live example app](https://omesh-flutter.renan.gg/);
- More to come.

## Getting Started 🚀

On your Flutter App project, install the package via the following command:

```sh
flutter pub add mesh
```

Most user-facing APIs are found under the following import:

```dart
import 'package:mesh/mesh.dart';
```

# Usage examples 📖

You can see all the examples below live in the [example app](https://omesh-flutter.renan.gg/)).

### 1. Basic example

A simple usage of a 3x3 mesh with colors in each vertex

Result:

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/basic_example.png" width="500">

Code:

```dart
OMeshGradient(
    meshes: [
      OMeshRect(
          width: 3,
          height: 3,
          vertices: [
              // Positions are in a normalized space
              // where top-left is 0,0 and bottom right is 1,1


              // use // to mark the end of rows
              // so the dart auto formatter will respect your spacing


              (-0.06, -0.08).v, (0.58, -0.05).v,  (1.36, 0.04).v, // Row 1

              (-0.02, 0.31).v, (0.44, 0.63).v, (1.11, 0.4).v, // Row 2

              (-0.01, 1.01).v,  (1.01, 1.0).v,  (1.02, 0.73).v, // Row 3
          ],
          colors: const [
              Color(0xffa52b68), Color(0xff4693a9), Color(0xff4693a9), // Row 1

              Color(0xffa52ba0), Color(0xffe8dad4), Color(0xff4693a9), // Row 2

              Color(0xff9715a9), Color(0xff4693a9), Color(0xff4693a9), // Row 3
          ],
      ),
    ],
);
```

### 2. Not so basic example

More advanced example with different colors in each vertex, bezier vertices and color inference

Result:

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/advanced_example.png" width="500">

Code:

```dart
OMeshGradient(
    meshes: [
      OMeshRect(
          width: 5,
          height: 5,
          fallbackColor: const Color(0xffade3fa),
          backgroundColor: const Color(0xffcae3ec),
          vertices: [
              (-0.06, -0.01).v,  (0.24, -0.07).v, (0.51, -0.11).v,  (0.74, -0.05).v, (1.03, -0.02).v, // Row 1

              (-0.04, 0.34).v, (0.25, 0.29).v,  (0.51, 0.17).v,  (0.75, 0.25).v,  (1.03, 0.27).v, // Row 2

              // Notice that some of the vertices below have custom bezier
              // control points. These modify the curved distortion
              // of the mesh

              (-0.05, 0.44).v,
              (0.15, 0.61).v.bezier(
                  east: (0.25, 0.57).v,
                  west: (0.05, 0.65).v,
              ),
              (0.48, 0.44).v.bezier(
                  east: (0.66, 0.43).v,
                  west: (0.3, 0.47).v,
              ),
              (0.81, 0.51).v.bezier(
                  east: (0.89, 0.51).v,
                  west: (0.68, 0.48).v,
              ),
              (1.03, 0.4).v, // Row 3

              (-0.06, 0.67).v,
              (0.15, 0.65).v.bezier(
                  east: (0.25, 0.61).v,
                  west: (0.07, 0.68).v,
              ),
              (0.48, 0.54).v.bezier(
                  east: (0.69, 0.55).v,
                  west: (0.28, 0.56).v,
              ),
              (0.92, 0.67).v.bezier(
                  north: (0.92, 0.6).v,
              ),
              (1.03, 0.7).v, // Row 4

              (-0.03, 1.04).v, (0.35, 1.02).v, (0.65, 1.06).v, (0.93, 1.02).v, (1.07, 1.03).v, // Row 5
          ],
          colors: const [
              // Null colors will fallback to 'fallbackColor'
              null, null,null, null, null, // Row 1

              Color(0xffeef8ff),
              Color(0xffd5ebff),
              Color(0xffedf5ff),
              Color(0xffedf5ff),
              Color(0xffedf5ff), // Row 2

              // Colors with opacity will blend with the 'backgroundColor'
              Color(0x73efe8ff),
              Color(0x73efe8ff),
              Color(0x54efe8ff),
              Color(0x73efe8ff),
              Color(0x73efe8ff), // Row 3

              Color(0xff003e48),
              Color(0xff00495b),
              Color(0xff004e5b),
              Color(0xff004e5b),
              Color(0xff004e5b), // Row 4

              Color(0xf7010c0c),
              Color(0xf7011515),
              Color(0xf7011e1e),
              Color(0xf7013131),
              Color(0xff025352), // Row 5
          ],
      ),
    ],
);
```

### 3. Intrinsic animation example

An example to illustrate animation on state change.

In this example the mesh will distort after a button click.

Result:

<p float="left">
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/intrinsic_example_1.png" width="300"> 
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/intrinsic_example_2.png" width="300">
</p>

Code:

```dart
class MyWidget extends StatefulWidget {
  const MyWidget({super.key});

  @override
  State<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<MyWidget> {
  bool distorted = false;

  @override
  Widget build(BuildContext context) {
    final middle = distorted ? 0.57 : 0.33;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedOMeshGradient(
            size: const Size(400, 400),
            curve: Curves.easeInOut,
            tessellation: 14, // custom tessellation factor, use this with care
            duration: const Duration(seconds: 1),
            meshes: [
              OMeshRect(
                width: 3,
                height: 4,
                colorSpace: OMeshColorSpace.linear,
                vertices: [
                  (0.0, 0.0).v, (0.5, 0.0).v, (1.0, 0.0).v, //

                  (0.0, 0.33).v,
                  (middle, middle).v.bezier(
                        east: (middle + (0.9 - middle), middle).v,
                        west: (middle - (middle - 0.1), middle).v,
                      ),
                  (1.0, 0.33).v, //

                  (0.0, 0.66).v,
                  (middle, 0.66).v.bezier(),
                  (1.0, 0.66).v, //

                  (0.0, 1.0).v, (0.5, 1.0).v, (1.0, 1.0).v, //
                ],
                colors: const [
                  Colors.red, Colors.green, Colors.blue, //
                  Colors.yellow, Colors.purple, Colors.orange, //
                  Colors.teal, Colors.green, Colors.pink, //
                  Colors.cyan, Colors.pinkAccent, Colors.amber, //
                ],
              ),
            ],
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                distorted = !distorted;
              });
            },
            child: Text(distorted ? 'Reset' : 'Distort'),
          ),
        ],
      ),
    );
  }
}

```

### 4. Custom animation example

An example to illustrate animation from an animation controller.

Result (animation frames):

<p float="left">
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/animation_example_1.png" width="150"> 
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/animation_example_2.png" width="150"> 
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/animation_example_3.png" width="150"> 
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/animation_example_4.png" width="150"> 
</p>

Code:

```dart

// Some syntax-sugarring

extension on OVertex {
  OVertex to(OVertex b, double t) => lerpTo(b, t);
}

extension on Color? {
  Color? to(Color? b, double t) => Color.lerp(this, b, t);
}

typedef C = Colors;

// Now the actual example


class MyWidget extends StatefulWidget {
  const MyWidget({super.key});

  @override
  State<MyWidget> createState() => _MyWidgetState();
}

class _MyWidgetState extends State<MyWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(vsync: this)
    ..duration = const Duration(seconds: 5)
    ..forward()
    ..addListener(() {
      if (controller.value == 1.0) {
        controller.animateTo(0, curve: Curves.easeInOutQuint);
      }
      if (controller.value == 0.0) {
        controller.animateTo(1, curve: Curves.easeInOutCubic);
      }
    });

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 500,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final dt = controller.value;
          return OMeshGradient(
            tessellation: 12,
            size: Size.infinite,
            meshes: [
              OMeshRect(
                width: 3,
                height: 4,
                // We have some different color spaces available
                colorSpace: OMeshColorSpace.lab,
                fallbackColor: C.transparent,
                vertices: [
                  (0.0, 0.3).v.to((0.0, 0.0).v, dt),
                  (0.5, 0.15).v.to((0.5, 0.1).v, dt * dt),
                  (1.0, -0.1).v.to((1.0, 0.3).v, dt * dt), //

                  (-0.05, 0.68).v.to((0.0, 0.45).v, dt),
                  (0.63, 0.3).v.to((0.48, 0.54).v, dt),
                  (1.0, 0.1).v.to((1.0, 0.6).v, dt), //

                  (-0.2, 0.92).v.to((0.0, 0.58).v, dt),
                  (0.32, 0.72).v.to((0.58, 0.69).v, dt * dt),
                  (1.0, 0.3).v.to((1.0, 0.8).v, dt), //

                  (0.0, 1.2).v.to((0.0, 0.86).v, dt),
                  (0.5, 0.88).v.to((0.5, 0.95).v, dt),
                  (1.0, 0.82).v.to((1.0, 1.0).v, dt), //
                ],
                colors: [
                  null, null, null, //

                  C.orange[500]
                      ?.withAlpha((255 * 0.8).floor())
                      .to(const Color.fromARGB(255, 10, 33, 122), dt),
                  C.orange[200]
                      ?.withAlpha((255 * 0.8).floor())
                      .to(const Color.fromARGB(252, 103, 48, 205), dt),
                  C.orange[400]
                      ?.withAlpha((255 * 0.9).floor())
                      .to(const Color.fromARGB(252, 103, 53, 128), dt), //

                  C.orange[900].to(const Color.fromARGB(224, 53, 53, 54), dt),
                  C.orange[800]
                      ?.withAlpha((255 * 0.98).floor())
                      .to(const Color.fromARGB(255, 103, 48, 205), dt),
                  C.orange[900].to(const Color.fromARGB(255, 83, 0, 124), dt), //

                  null, null, null, //
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

```

### 5. Dither

Slow, dark gradients can show bands, because each color channel has only 256 levels. Dither adds plus or minus one color level before colors are rounded, which breaks up the bands.

Dither is on by default in `OMeshGradient`, `AnimatedOMeshGradient` and `OMeshRectPaint`.

Result on a dark, fully opaque mesh. Top: as drawn. Bottom: brightened 4× to show the bands.

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/dither_example.png" width="500">

To turn it off:

```dart
OMeshGradient(
  meshes: [myMesh],
  dither: false,
)
```

On Impeller, dither removes bands on opaque meshes but not on translucent ones.

### 6. Grain

Add film grain with `OMeshGrain`. It works on `OMeshGradient`, `AnimatedOMeshGradient` and `OMeshRectPaint`.

Result:

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/grain_example.webp" width="500">

Code:

```dart
OMeshGradient(
  meshes: [myMesh],
  grain: const OMeshGrain(
    amount: 0.05, // visible grain; 0 turns it off
    scatter: 12, // random lookup offset in logical pixels; 0 turns it off
  ),
)
```

| Parameter | Default | What it does |
| --- | --- | --- |
| `amount` | `0.05` | Visible grain, as a fraction of full scale. Around 0.05 is subtle, 0.2 is heavy. One mesh is drawn twice on every paint, with noise between the two draws. Several meshes, or one with `scatter`, are drawn once, and the grain is laid over the result. On the web with the CanvasKit renderer, one mesh with `scatter` is still drawn twice for its grain. |
| `scatter` | `12` | Takes the color of each pixel from a random point up to this many logical pixels away, for a sandy edge between colors. The meshes are drawn once, and the scatter is laid over the result. |
| `shadows`, `midtones`, `highlights` | `0.6`, `1`, `0.5` | How strong the grain is in dark, middle and bright areas. Near black and white each color channel gets less grain, and none at pure black or white, so the grain keeps the average color. |
| `seed` | `0` | Picks a different random pattern. |

`OMeshGrain.none`, or a null `grain`, draws the mesh with no grain.

In a gradient with one mesh and no `scatter`, a see-through color takes its grain from its own color: over a background color or another patch, a channel at 0 gets no grain. See the `OMeshRectPaint` docs for the cases.

With `scatter`, or with grain over several meshes, a gradient larger than 4096 physical pixels on a side is drawn smaller and scaled up. This does not happen on the web with the CanvasKit renderer.

### 7. Several meshes

`OMeshGradient` and `AnimatedOMeshGradient` paint their `meshes` on top of each other, the first one at the bottom. Each mesh has a `blendMode` and an `opacity`.

Result:

<img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/several_meshes_example.webp" width="500">

Code:

```dart
OMeshGradient(
  meshes: [
    night,
    ember.copyWith(blendMode: OMeshBlendMode.screen),
    haze.copyWith(blendMode: OMeshBlendMode.hardLight, opacity: 0.6),
  ],
)
```

`OMeshBlendMode` has the blend modes of the web. A mesh also blends with what is painted behind the widget where the meshes under it are see-through.

`grain` lies once over the finished picture, like a sheet of glass on top of all the meshes. It stays in place while the meshes move. With grain or scatter, the meshes are blended with each other first, and what they make goes onto the page with the blend mode of the first mesh.

`tessellation` and `dither` apply to every mesh. With `AnimatedOMeshGradient`, an added mesh fades in and a removed one fades out.

To share the meshes of a gradient as text, use `getHashFromMeshes` and `getMeshesFromHash` from `package:mesh/hash.dart`:

```dart
final hash = getHashFromMeshes(meshes);

OMeshGradient(meshes: getMeshesFromHash(hash))
```

A hash rounds the `opacity` of a mesh to steps of 0.5%, and keeps coordinates and colors exactly.

It can also hold how the meshes are drawn. Each setting is optional:

```dart
final hash = getHashFromMeshes(
  meshes,
  settings: const OMeshRenderSettings(
    tessellation: 14,
    dither: true,
    grain: OMeshGrain(amount: 0.05, scatter: 12),
  ),
);

final settings = getRenderSettingsFromHash(hash);

OMeshGradient(
  meshes: getMeshesFromHash(hash),
  tessellation: settings?.tessellation,
  dither: settings?.dither ?? true,
  grain: settings?.grain,
)
```

`getRenderSettingsFromHash` returns null for a hash that holds only meshes.

## Troubleshooting

Known situations where O'Mesh doesn't seem to behave the way it is supposed to.

### Holy smokes, my mesh animation is slow

This may be caused by too many triangles in your mesh

The number of triangles in a mesh can be described by `(width-1) * (height-1) * (tessellationFactor ^ 2) * 2`.

The default tessellation factor is 12, consider lowering that value for small-sized containers or
meshes with too many vertices. It must be at least 1, and values above 30 are painted with 30. See below the visual impacts of a change in the tessellation factor.

Every mesh in `meshes` is drawn on every paint, so each one adds its own cost.

A grain `amount` above 0 without `scatter` draws a single mesh twice on every paint. `scatter`, and the grain of several meshes, draw the meshes once and then go over the whole gradient once more. On the web with the CanvasKit renderer, a single mesh with `scatter` is still drawn twice for its grain. For animated meshes on slow devices, try without grain.

### I see some artifacts when the mesh is distorted

Visible triangles may be caused by not enough tessellation in the mesh. A high tessellation factor gives more
accurate curves, with a performance cost. The default tessellation factor is around 12, which should be enough
for most mesh designs.
This, of course, may not be true for all mesh gradient designs and screen sizes. If you need more accurate
curves, consider raising the tessellation factor, if the target devices can take the extra performance toll when
animation.

See below the differences between different tessellation factors (3 and 30):

<p float="left">
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/tess_1.png" width="200"> 
    <img src="https://raw.githubusercontent.com/renancaraujo/omesh/main/flutter/mesh/doc/assets/tess_2.png" width="200">
</p>

### I see bands in my dark gradient

Check that `dither` isn't set to `false`. See [Dither](#5-dither).

On Impeller, dither cannot remove bands from transparent meshes, because Impeller rounds each translucent patch to 8 bits before blending it over the background. Use opaque colors where bands show.

---

If you still have issues, feel free to report them in the Issues tab on [Github](https://github.com/renancaraujo/omesh).

---

## Thanks

This work wouldn't be possible without some special people:

- Luke Pighetti for nerd-sniping me about this a year ago
- Lots of mathematicians behind the theories that sustain this package
- The Dart and Flutter folks at Google
- My mom, who gave birth to me

---

[license_badge]: https://img.shields.io/badge/License-MPL_2.0-brightgreen.svg
[license_link]: https://opensource.org/license/mpl-2-0
[pub_link]: https://mesh.pckg.pub
[pub_badge]: https://img.shields.io/pub/v/mesh.svg
