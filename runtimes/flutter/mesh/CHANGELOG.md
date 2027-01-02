# v0.6.0-pre4

- fix: infer control points without pinched folds, jumps or bare edges [#98](https://github.com/renancaraujo/omesh/pull/98)

# v0.6.0-pre3

- perf: draw the debug dots in one draw and one blend [#101](https://github.com/renancaraujo/omesh/pull/101)
- docs: fill the gaps about several meshes [#100](https://github.com/renancaraujo/omesh/pull/100)
- feat!: draw several meshes with OMeshGradient [#97](https://github.com/renancaraujo/omesh/pull/97)

# v0.6.0-pre2

- feat: add OMeshGrain for film grain and scatter, drawn in two passes [#95](https://github.com/renancaraujo/omesh/pull/95)
- docs: add mesh-gradient skill, update metadata, and fix examples [#91](https://github.com/renancaraujo/omesh/pull/91)
- fix: paint debug dots on the canvas so the mesh does not distort them [#89](https://github.com/renancaraujo/omesh/pull/89)
- feat!: add the oklab color space as the default and make lab CIELAB again [#83](https://github.com/renancaraujo/omesh/pull/83)
- perf: convert colors and slopes once per mesh instead of per pixel [#82](https://github.com/renancaraujo/omesh/pull/82)
- fix: clamp Coons alpha and cut off near-zero alpha in Oklab [#81](https://github.com/renancaraujo/omesh/pull/81)

# v0.6.0-pre1

- feat(hash)!: make binary format shorter on v2 [#44](https://github.com/renancaraujo/omesh/pull/44)
- feat!: mix lab colors in Oklab and smooth colors with cubic curves [#79](https://github.com/renancaraujo/omesh/pull/79)
- feat!: dither mesh gradients by default to remove banding [#65](https://github.com/renancaraujo/omesh/pull/65)

# v0.5.4

- perf: key texture grid cache on paint size instead of rect origin [#75](https://github.com/renancaraujo/omesh/pull/75)
- perf: tessellate each patch point once and draw indexed triangles [#52](https://github.com/renancaraujo/omesh/pull/52)

# v0.5.3

- fix(hash): generate identical hashes on VM and web [#64](https://github.com/renancaraujo/omesh/pull/64)
- fix: paint the right colors when the rect is away from the origin [#68](https://github.com/renancaraujo/omesh/pull/68)

# v0.5.2

- fix: render xyY meshes with black or transparent corners [#61](https://github.com/renancaraujo/omesh/pull/61)
- fix: make OMeshRect.hashCode consistent with == [#58](https://github.com/renancaraujo/omesh/pull/58)

# v0.5.1

- fix: avoid blank frame on hero transitions [#36](https://github.com/renancaraujo/omesh/pull/36)

# v0.5.0

- feat: **Breaking** remove deprecated impeller API [#28](https://github.com/renancaraujo/omesh/pull/28)
- feat: introduce mesh hash [#20](https://github.com/renancaraujo/omesh/pull/20)

# v0.4.3

- feat: support wide gamut colors [#25](https://github.com/renancaraujo/omesh/pull/25)

# v0.4.2

- feat: deprecate impeller compatibility mode [#22](https://github.com/renancaraujo/omesh/pull/22)
- feat: remove impeller compatibility mode [#21](https://github.com/renancaraujo/omesh/pull/21)

# v0.4.1

- feat: add macos impeller flag [#17](https://github.com/renancaraujo/omesh/pull/17)
- fix: cache breaking and equality [#16](https://github.com/renancaraujo/omesh/pull/16)

# v0.4.0

- feat: Animated mesh gradients are up to 2x faster now thanks to @jonahwilliams [#10](https://github.com/renancaraujo/omesh/pull/10)
- **Breaking** feat: with the performance gain, `OVertex` is no longer a `Vector2` subclass. See the breaking changes on [#12](https://github.com/renancaraujo/omesh/pull/12)
- **Breaking** feat: fix mesh gradiens on Impeller by fooling Impeller. `impellerCompatibilityMode` was removed [#13](https://github.com/renancaraujo/omesh/pull/13).

# v0.3.0

- chore: add addtional links to readme
- fix: artfacts on the web on Flutter 3.24
- feat: add repaint boundary by default

# v0.2.1

- Fix readme images on pub.dev

# v0.2.0

- First release 🐣