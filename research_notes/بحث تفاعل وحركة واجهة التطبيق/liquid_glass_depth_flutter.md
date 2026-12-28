# Rendering liquid glass, 3D depth, lighting and tilt in Flutter

Research date: 28 December 2026. Target: Flutter 3.47 (Impeller), Android first, pure-black UI.

**How to read the source marks in this file**

- **[READ]** — I read the text on the source page (or its raw source file on GitHub) in this session.
- **[SNIPPET]** — the claim comes only from a web-search result summary; the page itself was not opened. Treat as unverified.
- **[PROPOSAL]** — a starting value or design suggested by the researcher. It is not from a source and has not been measured on a device.

**Network limits in this session.** `docs.flutter.dev`, `api.flutter.dev` (direct), `kube.io` and `iquilezles.org` could not be reached. Flutter documentation was read from its source files in the `flutter/website` and `flutter/flutter` GitHub repositories instead (same text that the sites publish). The kube.io refraction article and Inigo Quilez's SDF article were **not** read.

**No code in this file was compiled or run.** The GLSL and Dart below are written against the documented API contracts and must be tested on a device.

---

## 1. How Apple describes Liquid Glass, and what changed later for legibility

### Takeaway
Apple defines Liquid Glass by *lensing* (bending and concentrating light at the edge rather than scattering it), reserves it for the navigation layer floating above content, forbids glass on glass and glass in the content layer, and asks for colour only on primary actions. Since launch Apple has moved steadily toward more opacity and contrast: a Clear/Tinted switch in iOS 26.1 and a continuous Clear-to-Tinted slider in iOS 27.

### Cited Findings

**Optics and motion (WWDC25 session 219, "Meet Liquid Glass") [READ]**
- "The primary way Liquid Glass visually defines itself is through something called Lensing." "Where as previous materials scattered light, this new set of materials dynamically bends, shapes, and concentrates light in real time." — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Highlights: "Light sources inside of this environment shine on the material producing highlights that respond to geometry just as you'd expect." "And in some cases, the lighting responds to device motion, making it feel like Liquid Glass is aware of its position in the real world." Note the wording "in some cases" — it is not on every element. — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Interaction: "Liquid Glass responds to interaction by instantly flexing and energizing with light." It has "an inherent gel-like flexibility". — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Morphing: "As you go between states in an app, Liquid Glass dynamically morphs between the controls in each context." Menus: "the bubble simply pops open". — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Appearing and disappearing: "Instead of fading, Liquid Glass objects materialize in and out by gradually modulating the light bending and lensing". — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Adaptive shadow: the element "increases the opacity of its shadow when it is over text" and "lowers the opacity of its shadow when it is over a solid light background." — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Size dependence: small elements (navigation bars, tab bars) "flip from light to dark based on the background"; large ones (menus, sidebars) "don't flip from light to dark. Their surface area is too big". At larger sizes the material "casts deeper, richer shadows, has more pronounced lensing and refraction effects, and a softer scattering of light." — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- Scroll edge effect: the default "gently dissolves the content into the background, lifting the glass visually above the moving content"; over darker content it "switches to apply a subtle dimming instead"; a "hard" style is applied uniformly for pinned accessories. — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)

**Variants [READ]**
- "There are two to choose from: Regular and Clear. They should never be mixed." Regular "works in any size, over any content". Clear "does not have adaptive behaviors. It is permanently more transparent" and "needs a dimming layer to darken the underlying content." Clear is allowed only when all three hold: the element is over media-rich content, the content is not harmed by a dimming layer, and the content on top is bold and bright. — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- HIG: "If the underlying content is bright, consider adding a dark dimming layer of 35% opacity." The regular variant "blurs and adjusts the luminosity of background content to maintain legibility". — [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)

**Where it may and may not be used [READ]**
- "It is best reserved for the navigation layer that floats above the content of your app." "Always avoid glass on glass." For things placed on glass, "use fills, transparency, and vibrancy for the top elements". — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- "Don't use Liquid Glass in the content layer." Exception: transient interactive parts of controls such as sliders and toggles take a glass look while activated. — [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- "Use Liquid Glass effects sparingly… Limit these effects to the most important functional elements in your app." — [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- Avoid steady-state "intersections between content and Liquid Glass". — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)

**Colour and tint [READ]**
- "Selecting a color generates a range of tones that are mapped to content brightness underneath the tinted element." "Tinting should only be used to bring emphasis to primary elements and actions". "If you want to imbue color into your app, do it in the content layer instead." — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)
- "By default, Liquid Glass has no inherent color, and instead takes on colors from the content directly behind it." "Apply color sparingly… To emphasize primary actions, apply color to the background rather than to symbols or text… Refrain from adding color to the background of multiple controls." Larger elements such as sidebars appear "more opaque … to preserve legibility". — [HIG Color](https://developer.apple.com/design/human-interface-guidelines/color)

**Accessibility behaviour [READ]**
- Reduce Transparency "makes Liquid Glass frostier and obscures more of the content behind it." Increase Contrast "makes elements predominantly black or white and highlights them with a contrasting border." Reduce Motion "decreases the intensity of some effects and disables any elastic properties for the material." — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/)

**Later changes for legibility**
- HIG Materials change log: "June 9, 2025 — Added guidance for Liquid Glass"; "September 9, 2025 — Updated guidance for Liquid Glass". No later entry was on the page when read. [READ] — [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- The HIG now says the variants' appearance "can differ in response to certain system settings, like if people choose a preferred look for Liquid Glass in their device's settings, or turn on accessibility settings that reduce transparency or increase contrast". [READ] — [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- iOS 26.1 (October 2025) added a Clear/Tinted choice; Apple's wording for Tinted is that it "increases opacity and adds more contrast". [SNIPPET] — [MacRumors](https://www.macrumors.com/2025/10/20/ios-26-1-transparency-option-liquid-glass/), [9to5Mac](https://9to5mac.com/2025/10/21/ios-26-1s-new-liquid-glass-setting-is-a-win-for-apple-and-users-alike/), [TidBITS](https://tidbits.com/2025/10/21/ios-26-1-to-add-optional-opacity-to-liquid-glass/)
- iOS 27 replaced that switch with a continuous slider. [SNIPPET] for the Settings location (Settings > Appearance > Liquid Glass) and for Apple's phrase "exceptional readability with more uniform refraction and improved contrast" — [MacRumors how-to](https://www.macrumors.com/how-to/ios-27-tone-down-liquid-glass-transparency/), [Wikipedia: Liquid Glass](https://en.wikipedia.org/wiki/Liquid_Glass). The slider's existence is confirmed by a primary developer source: "iOS 27 has a Liquid Glass slider in Settings, from Clear (`0`) to Tinted (`1`)." [READ] — [liquid_glass_renderer README](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/README.md)
- Measured shape of Apple's iOS 27 glass, as fitted by the `liquid_glass_renderer` authors against captures of Apple's glass (their numbers, not Apple's) [READ]: bevel width 20 logical px; rim samples 60 logical px inside the silhouette; glint line 1.2 pt wide, "equally bright on both walls"; dark border 0.75 pt just outside the silhouette; regular-glass blur at toolbar size 4.5 / 6.9 / 18.7 pt at slider positions 0 / 0.5 / 1; clear-glass blur 0.35 / 1.28 / 16.4 pt; "iOS 27 regular and clear glass show none" for chromatic dispersion. — [liquid_glass_renderer README](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/README.md)

### Inferences
- For this app the Apple rules map cleanly onto the brief: glass only on the top bar, bottom bar and sheets (navigation layer); bento tiles are content layer and must **not** be glass — they need the non-glass depth treatment in section 4.
- Apple's shipped iOS 27 glass has **no chromatic dispersion** according to the package authors' captures. Chromatic aberration is therefore an "over the top" stylistic extra, not part of an accurate Apple look. If used, keep it small and confined to the bevel.
- White primary buttons and white key figures are consistent with Apple's "colour only for emphasis" rule; user-data colour lives in the content layer, as Apple recommends.
- Direction of travel at Apple is toward more frost and contrast. Building an in-app "glass intensity" setting (clear → tinted → solid) follows the platform and doubles as the performance fallback.
- A sheet is a *large* element in Apple's terms: it should be more opaque, not flip light/dark, and carry text — use the frostier end of the range for sheets and the clearer end for the bars.

### Gaps
- I did not read an Apple primary page for iOS 26.1, 26.2 or iOS 27 changes (release notes or WWDC26 sessions). Everything about those releases except the slider's existence is [SNIPPET].
- Whether the iOS 26.2 lock-screen clock control shipped, and in what form, is unconfirmed; sources found disagreed (slider versus switch).
- Apple does not publish refractive index, bevel width, blur radii or spring constants for Liquid Glass. All numeric values above are third-party fits.
- Which elements get motion-reactive highlights ("in some cases") is not specified by Apple.

---

## 2. Flutter implementations as of December 2026

### Takeaway
There are two technical routes: a custom fragment shader run as a backdrop filter (`BackdropFilter` + `ImageFilter.shader`, Impeller only, stable API), or the experimental Flutter GPU pipeline used by `liquid_glass_renderer` 1.0 pre-releases. For an Android-first app on Xiaomi/Redmi and Samsung hardware, the backdrop-shader route is the safer base because it uses a stable API and is documented to work on Impeller's OpenGL ES backend, which many MediaTek and older Exynos phones are forced onto.

### Cited Findings

**Core Flutter APIs [READ — read from repository sources, not the rendered sites]**
- `ImageFilter.shader`: "The `ImageFilter` API for custom shaders is only supported by the Impeller backend. Using it on other backends will throw an error." — [Flutter docs: fragment shaders](https://docs.flutter.dev/ui/design/graphics/fragment-shaders) (read at [source](https://github.com/flutter/website/blob/main/sites/docs/src/content/ui/design/graphics/fragment-shaders.md))
- Uniform contract: "The first `sampler2D` uniform is set to the filter input image, and the first float uniform, which must be a `vec2`, is set to the image's width and height… you should not set them from your Dart code." — same page
- Engine check in `dart:ui`: `ImageFilter.shader(FragmentShader shader, {FilterQuality filterQuality = FilterQuality.none})` throws `UnsupportedError('ImageFilter.shader only supported with Impeller rendering engine.')`; runtime test is `ImageFilter.isShaderFilterSupported`. Default sampling of the input is `FilterQuality.none`. — [painting.dart](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/ui/painting.dart)
- OpenGL ES: "When Impeller uses the OpenGL(ES) backend, the y-axis direction is reversed. Custom fragment shaders must invert the y-axis on GLES or they will render upside-down." The macro is `IMPELLER_TARGET_OPENGLES`. — [painting.dart](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/ui/painting.dart)
- Clip: "Without a `ClipRect` the `BackdropFilter` will be applied to the whole screen." — [Flutter docs: fragment shaders](https://docs.flutter.dev/ui/design/graphics/fragment-shaders)
- GLSL limits: no UBOs/SSBOs; `sampler2D` only; only two-argument `texture()`; no extra varyings; no unsigned integers or booleans; no vertex shaders. Output must be premultiplied alpha in 0..1. Sampler tile mode is clamp only. Use `FlutterFragCoord()`, not `gl_FragCoord`. — same page
- Uniform setting API in current docs is by name: `shader.getUniformFloat('uScale').set(42.0)`, plus `getUniformVec2/3/4` and `getImageSampler`. "Any float uniforms that are left uninitialized will default to `0.0`." — same page. *Flag: this named-uniform API is newer than the index-based `setFloat(index, value)` that most packages and tutorials still show.*
- Shaders are declared under `flutter: shaders:` in `pubspec.yaml` and loaded with `FragmentProgram.fromAsset`. — same page
- Sharing a backdrop capture: `BackdropGroup` + `BackdropFilter.grouped`, or an explicit `backdropGroupKey`. "Sharing a backdrop filter layer will improve the performance of multiple backdrop filters." Filters in a group must be identical to collapse into one pass; a bounded blur prevents collapsing "though the initial backdrop capture is still shared". "Backdrop filters that overlap with each other should not use the same backdrop key". — [basic.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/basic.dart)
- `BackdropFilter` "is relatively expensive, especially if the filter is non-local, such as a blur." — [basic.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/basic.dart)

**Renderer availability [READ]**
- "Impeller is the only supported rendering engine on iOS". Android: "available and enabled by default on Android API 29+. On devices running lower versions of Android or don't support Vulkan, Impeller falls back to the legacy OpenGL renderer." macOS, Windows and Linux: "available and enabled by default as of Flutter 3.47." Web: "currently uses Skia". — [Impeller page](https://docs.flutter.dev/perf/impeller) (read at [source](https://github.com/flutter/website/blob/main/sites/docs/src/content/perf/impeller.md))
- Android backend selection in the engine source: Vulkan is skipped (Impeller OpenGL ES used instead) on emulators; on Huawei devices; on MediaTek devices whose **vendor** API level is below 31; and on a list of SoC board names — `exynos7870, 7880, 7872, 7884, 7885, 7904, 8890, 8895, 9609, 9610, 9611, 9810, 9820, 9825` and `rk30sdk`. Further bad drivers are blocked by GPU in `impeller::DriverInfoVK::IsKnownBadDriver` (not read). — [android_context_dynamic_impeller.cc](https://github.com/flutter/flutter/blob/master/engine/src/flutter/shell/platform/android/android_context_dynamic_impeller.cc)
- Impeller's Android design doc: Vulkan needs Vulkan 1.1 and Android 10 (API 29); otherwise OpenGL ES. — [Impeller Android doc](https://github.com/flutter/flutter/blob/master/docs/engine/impeller/docs/android.md)
- Flutter GPU: "in an early preview state and does not guarantee API stability"; "currently requires Impeller"; "switching to the master channel is strongly recommended." — [Flutter-GPU.md](https://github.com/flutter/flutter/blob/master/docs/engine/impeller/Flutter-GPU.md)

**`liquid_glass_renderer` (whynotmake.it) [READ: README, pubspec, changelog, performance audit]**
- Version `1.0.0-dev.3`; pub.dev lists no stable release at all — newest older line is `0.2.0-dev.4`. — [pubspec](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/pubspec.yaml), [pub.dev versions](https://pub.dev/packages/liquid_glass_renderer/versions)
- "`1.0.0-dev` replaces the whole API of `0.2.x`… Full glass needs Impeller and the Flutter GPU API, which is still in preview. APIs and rendering may change before 1.0." Requires Flutter 3.47+. Flutter GPU is switched on with `--enable-flutter-gpu`, `FLTEnableFlutterGPU` in `Info.plist`, or the `io.flutter.embedding.android.EnableFlutterGPU` manifest meta-data. — [README](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/README.md)
- Tested platforms: iOS, Android, macOS. Web renders the fallback. "Wherever full glass is unavailable, layers switch to `FakeGlass` automatically" (Skia, web, no Flutter GPU). — README
- Features: refraction through a rounded bevel, frost (blur), tint with a brightness-adaptive colour model, directional glint, dark contour border, inner bevel shadow, exterior shadows, shape blending (`LiquidGlassBlendGroup`, default `blend` 20 logical px), `dispersion` (default 0), `LiquidGlassVisibility` (dissolve by reducing refraction), `GlassGlow` (touch glow), `LiquidStretch` (squash and stretch on drag), iOS 27 presets (`ios27Regular`, `ios27Clear`) with `tintAmount` 0..1. — README
- Shapes: `LiquidRoundedSuperellipse`, `LiquidOval`, `LiquidRoundedRectangle`, "each with one corner radius". — README
- Limits: "Experimental: not yet battle-tested in production apps"; "At most 16 shapes per layer"; "One corner radius per shape"; "A glass widget's child is painted on top of the glass, never refracted by it." — README
- Android output is SDR: "Android: 8-bit surfaces, so the glint is SDR." — README
- A Mali-under-Vulkan shader miscompile was fixed in dev.2 (a ternary returned 0 on Pixel 8 / Pixel 9 Pro); "Metal and Impeller OpenGL ES render correctly." This is evidence the authors do test Impeller OpenGL ES. — [CHANGELOG](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/CHANGELOG.md)
- All Android measurements in its audit are from a **Pixel 10**; there is no mid-range device data. — [performance audit](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/tool/results/performance-audit.md)

**`liquid_glass_widgets` (sdegenaar) [READ: pub.dev page via fetch tool summary]**
- Version 1.35.0, published 28 December 2026; requires Flutter ≥ 3.41.0; zero third-party dependencies; includes code from the `liquid_glass_renderer` project in-tree. — [pub.dev](https://pub.dev/packages/liquid_glass_widgets)
- Platform table: iOS Impeller (Metal), Android "Impeller (Vulkan / GLES)", macOS Impeller (Metal) get `premium` + `standard` + `minimal` + `solid` tiers; Web and Windows/Linux get the lighter `standard` shader plus `minimal` and `solid`. — [pub.dev](https://pub.dev/packages/liquid_glass_widgets)
- Tiers: `GlassQuality.premium` ("Impeller default for floating chrome, overlays & lifted lenses"), `GlassQuality.standard` ("lightweight shader for Web, Desktop, Skia & dense body surfaces"), a shader-free `minimal`, and opaque `GlassSurfaceStyle.solid`. Lists Snell's-law refraction, specular highlights, chromatic aberration, `LiquidGlassBlendGroup`, `GlassBackdropGroup`, `GlassAdaptiveScope(adaptiveQuality: true)`, and `await LiquidGlassWidgets.initialize()` for pre-warm. Says it honours Reduce Motion and Increase Contrast / Reduce Transparency automatically. — [pub.dev](https://pub.dev/packages/liquid_glass_widgets)
- Its only published benchmark is an iPhone 16 Pro (about 2.0 ms raster, 0 missed frames at 120 Hz for scaffold chrome). No Android numbers. — [pub.dev](https://pub.dev/packages/liquid_glass_widgets)

**`oc_liquid_glass` [READ: pub.dev page via fetch tool summary]**
- Version 0.3.0 ("6 months ago"); Android, iOS, macOS; "Works only on platforms that support Impeller engine"; refraction, blur, specular (`specAngle`, `specStrength`, `specPower`, `specWidth`), light band; grouped shapes limited to 4 per group; `OCLiquidGlassGroup.precacheShader()`. No chromatic aberration listed. — [pub.dev](https://pub.dev/packages/oc_liquid_glass)

**`Liquid-Glass-Engine` (devfahim00, GitHub only, not on pub.dev as far as found) [READ: README, MATH.md, PERFORMANCE.md, shader]**
- A single `ImageFilter.shader` backdrop shader ("exactly one `BackdropFilter` layer per element"), Flutter ≥ 3.27, exact Snell refraction with a convex circular-arc bezel, chromatic aberration, 5-tap frost, saturation, tint, Blinn-Phong rim light. A live construction probe decides between the shader path and a blur-plus-rim fallback. — [README](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/README.md)
- Its performance numbers were produced on a development container (Dart, x64), not on a phone GPU; there is no on-device frame data. — [PERFORMANCE.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/PERFORMANCE.md)

**Others [SNIPPET]**
- `real_liquid_glass` hosts Apple's native material on iOS 26+/macOS 26+ with a Flutter-drawn fallback elsewhere; `cupertino_liquid_glass` approximates the look with `BackdropFilter`, layered `CustomPainter` and springs (no refraction). — [pub.dev real_liquid_glass](https://pub.dev/packages/real_liquid_glass), [pub.dev cupertino_liquid_glass](https://pub.dev/packages/cupertino_liquid_glass)
- `flutter_liquid_glasses` lists "7-path chromatic dispersion" and needs `ImageFilter.shader`. — [pub.dev](https://pub.dev/packages/flutter_liquid_glasses)

### Comparison

| Option | Refraction | Dispersion | Blending of shapes | Lighting | Android Vulkan | Android OpenGL ES | iOS | Web | Desktop | Stability |
|---|---|---|---|---|---|---|---|---|---|---|
| Own shader via `BackdropFilter` + `ImageFilter.shader` | yes (you write it) | yes (2 extra taps) | only what you code (smooth-min of a few SDFs) | yes | yes | yes, with y-flip (documented) | yes | no (throws; need fallback) | yes on 3.47 (Impeller default) | stable public API |
| `liquid_glass_renderer` 1.0.0-dev.3 | yes | yes (`dispersion`, default 0) | yes, up to 16 shapes per layer | glint, contour, bevel shadow | yes (tested on Pixel 10) | not stated; falls back to `FakeGlass` where full glass is unavailable | yes | `FakeGlass` only | macOS tested; Windows/Linux not mentioned | pre-release on a preview engine API |
| `liquid_glass_widgets` 1.35.0 | yes (premium tier) | yes | yes | specular rims | yes | listed as supported | yes | lighter shader | lighter shader | stable versions, very frequent releases |
| `oc_liquid_glass` 0.3.0 | yes | not listed | up to 4 per group | specular angle, light band | Impeller only | not stated | yes | no | macOS | 0.x |
| `Liquid-Glass-Engine` | yes (exact Snell) | yes | no | Blinn-Phong rim | yes | y-flip handled in shader | yes | soft fallback | yes | GitHub only |

### Inferences
- **Device reality for this audience.** The Exynos board names in the engine's Vulkan skip-list and the "MediaTek vendor API < 31" rule mean a meaningful share of Samsung A/M-series and budget Redmi phones will run Impeller on OpenGL ES, not Vulkan. Which retail models map to those board names should be checked against the owner's analytics; I did not verify model names. Any glass design must be proven on a GLES phone, not only on a Vulkan flagship.
- **Recommended build path.** (a) Write one app-owned backdrop shader (section 3) behind `ImageFilter.isShaderFilterSupported` plus a try/catch construction probe. This gives refraction, dispersion and lighting with a stable API and one backdrop capture. (b) Evaluate `liquid_glass_widgets` or `liquid_glass_renderer` as a faster start if shape blending/morphing between controls is a must-have, accepting pre-release risk for the latter. Depending on a Flutter GPU pre-release for the app's main chrome is a risk the owner should accept knowingly.
- `ImageFilter.shader` gets exactly one input texture, so a shader that wants both a sharp and a blurred backdrop cannot have both from the public filter graph (the package audit states this). Frost must therefore be either `ImageFilter.compose(outer: shader, inner: blur)` (blur first, refract the blurred image) or a few taps inside the shader.
- Rounded *superellipse* (iOS-style continuous corner) silhouettes cannot be matched exactly by a simple rounded-rectangle SDF (the package audit says "`RSuperellipse` cannot be matched exactly by an SDF"). Either clip the glass with Flutter's own superellipse shape and accept a sub-pixel mismatch in the bevel, or use a package that already solved it.

### Gaps
- Whether Flutter GPU (and so `liquid_glass_renderer` full glass) works on Impeller's OpenGL ES backend on Android is **unconfirmed**. One search snippet (a third-party package page) said Flutter GPU is "Supported on the Vulkan backend only" and that draws can hang on GLES, citing flutter/flutter#177873 — but that issue, when read, is titled "[Android][Impeller-OpenGL ES] SVG and VG rendering crash or corruption after Vulkan fallback", is still open, and has 2026 reports from a Redmi Note 14 5G and Redmi Note 13. It is about vector-graphics rendering on GLES, not Flutter GPU. Treat GLES as a higher-risk backend in general.
- I could not open pub.dev scores, likes or download counts, nor GitHub star counts.
- `liquid_glass_widgets` details come from a fetch-tool summary of its pub.dev page; I did not read its source to confirm which API it renders with.
- Windows/Linux behaviour of every package is unverified. On 3.47 Impeller is default on desktop, but a search snippet mentioned desktop crash reports naming an `OpenGLESSDF` backend (flutter/flutter#190809) — not verified.

---

## 3. Shader math: rounded-rectangle SDF, bezel profile, Snell refraction, dispersion, specular and rim light

### Takeaway
Model the glass as a flat slab whose edge rolls off through a convex bezel of width B. Per pixel: signed distance to the rounded rectangle → normalised bezel coordinate → surface slope → Snell refraction of a straight-down view ray → an inward sampling offset along the SDF gradient. Dispersion is the same offset scaled per colour channel; lighting uses the same surface normal. Only the bevel refracts; the flat centre shows the backdrop undisplaced.

### Cited Findings

**Geometry and optics (from the Liquid-Glass-Engine derivation) [READ]**
- With `d` = inward distance from the edge and `s = d / B` in [0, 1]: height `z(s) = T·sqrt(s·(2 − s))`, slope `σ(s) = (T/B)·(1 − s)/sqrt(s·(2 − s))`. Slope is infinite at the rim and zero where the bezel meets the flat top, so there is no visible seam. — [MATH.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/MATH.md)
- Surface normal: `n̂ = (σ·m̂, 1)/sqrt(1 + σ²)` where `m̂` is the outward direction in the screen plane. View ray `v = (0, 0, −1)`, `η = 1/n`. `sin θt = η·sin θi`; `t = η·v + (η·cos θi − cos θt)·n̂`. Lateral component `t_xy = (η cos θi − cos θt)·sin θi` (negative, so inward); `t_z = −η + (η cos θi − cos θt)·cos θi`. Displacement `Δ(s) = z(s)·|t_xy / t_z|`. — [MATH.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/MATH.md)
- Resulting properties: `Δ(0) = 0`, `Δ(1) = 0`, a single peak inside the bezel; "Sampling is inward (magnifier / water-droplet behavior)". The rim ratio limit `sqrt(1 − η²)/η` is finite (1.118 for n = 1.5). — [MATH.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/MATH.md), [PERFORMANCE.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/PERFORMANCE.md)
- With T = 20, B = 26, n = 1.5 the exact physical peak is only `Δ_max = 3.8166 px` at `s = 0.1311`; the engine then scales the profile linearly up to a chosen maximum (default 22 logical px). — [PERFORMANCE.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/PERFORMANCE.md)
- Defaults in that engine: thickness 20, bezel width 26, index of refraction 1.5, refraction strength 22, light angle 135° (top-left), Blinn-Phong exponent 48, light vector `normalize(vec3(uLight, 0.75))`. — [README](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/README.md), [shader](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/packages/liquid_glass_engine/shaders/liquid_glass.frag)
- Rounded-rectangle SDF used there: `q = abs(p) − halfSize + r; return length(max(q, 0)) + min(max(q.x, q.y), 0) − r;` (negative inside). — [shader](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/packages/liquid_glass_engine/shaders/liquid_glass.frag)
- Chromatic aberration there: per-channel scales `S·(1 − 0.10·ca)`, `S`, `S·(1 + 0.14·ca)` for R, G, B ("blue bends more… crown-glass ordering"); cost is 3 texture taps instead of 1; with frost up to 7. — [MATH.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/MATH.md), [PERFORMANCE.md](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/docs/PERFORMANCE.md)

**How `liquid_glass_renderer` parameterises the same idea [READ]**
- "Glass is modeled as a flat face with a rounded bevel along its edge. Only the bevel refracts; the face shows the backdrop undisplaced." `refractionHeight` = bevel width (iOS 27: 20); `refractionAmount` = how far inside the silhouette the outermost pixel samples (iOS 27: 60); "The displacement falls off across the bevel as a quarter circle. Above a ratio of 1 to `refractionHeight`, content near the rim is mirrored, as on Apple's glass." — [README](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/README.md)
- Small shapes: "The bevel is at most a quarter of the short side, and the rim samples no deeper than the center line." — README
- Dispersion: "Red moves by `1 + dispersion / 2` and blue by `1 − dispersion / 2` times the edge displacement; negative values bend blue more, as real glass does." Default 0, "which is also the cheapest setting to render." — README
- Glint: "It recolors the glass instead of adding white: glass over color glints in that color." 1.2 pt wide. A "soft glint plateau (`0.6`)" replaced overexposing the first pixel. — README, [CHANGELOG](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/CHANGELOG.md)
- "The backdrop is always sampled bilinearly, so refracted lines move smoothly instead of snapping to whole pixels." — README. (Relevant because `ImageFilter.shader` defaults to `FilterQuality.none`.)
- Their shader avoids a ternary that Mali Vulkan drivers miscompiled, using `step()/mix()` instead. — CHANGELOG
- Shader micro-optimisation "moved every scenario by less than run noise… the shader is not a lever"; cost is dominated by the backdrop copy and blur. — [performance audit](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/tool/results/performance-audit.md)

**Flutter's own guidance on shader style [READ]**
- "ostensibly 'unoptimized' shader code filled with branches may significantly outperform the equivalent branchless optimized shader code when targeting newer GPU architectures"; test on both Metal and GLES. — [Impeller: writing efficient shaders](https://github.com/flutter/flutter/blob/master/docs/engine/impeller/docs/shader_optimization.md)

### Inferences

**Two calibration styles — pick one.**
1. *Physical*: set T, B, n and use Δ(s) as is. With realistic numbers the shift is only a few pixels (3.8 px peak in the example above), which reads as subtle.
2. *Apple-fitted*: ignore physical thickness and directly prescribe "the outermost pixel samples A logical px inside; fall off as a quarter circle across bevel width H" — for example `offset(s) = A·(1 − sqrt(s·(2 − s)))`, which is A at the rim and 0 at the inner edge of the bevel (a quarter-circle fall-off; the exact curve the package uses was not read from its shader). With H = 20 and A = 60 this mirrors content near the rim, which is the strong iOS look.
   For an "over the top but tasteful" result, style 2 (or style 1 scaled by a strength factor, as the engine does) is the practical choice.

**Reference shader (untested) for `BackdropFilter(filter: ImageFilter.shader(...))`.** Written to the documented contract: first uniform is a `vec2` the engine fills with the texture size, first `sampler2D` is the backdrop. It assumes the filter region equals the element's bounding box (wrap in a clip of the same size).

```glsl
#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

uniform vec2  uSize;        // ENGINE-SET: input texture size, device px (do not set from Dart)
uniform sampler2D uBackdrop;// ENGINE-SET: backdrop

uniform float uDpr;         // device px per logical px
uniform float uRadius;      // corner radius, logical px
uniform float uBezel;       // bevel width B, logical px
uniform float uThickness;   // slab thickness T, logical px
uniform float uIor;         // refractive index n (1.5 = crown glass)
uniform float uStrength;    // multiplier on the physical shift (1 = physical)
uniform float uDispersion;  // 0 = none
uniform vec2  uLight;       // unit vector in screen plane pointing TOWARD the light (y down)
uniform float uSpecular;    // glint strength
uniform float uRim;         // rim (Fresnel) strength
uniform vec4  uTint;        // straight RGBA wash over the glass face
uniform float uVisibility;  // 0..1, scales refraction and lighting (materialise in/out)

out vec4 fragColor;

vec3 tap(vec2 fc) {
  vec2 uv = fc / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;                 // Impeller GLES backend is y-flipped
#endif
  return texture(uBackdrop, uv).rgb; // clamp tile mode is the only one available
}

// Signed distance, negative inside. Exact for a rounded rectangle.
float sdRoundRect(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

// Analytic outward unit gradient of the same SDF (no finite differences).
vec2 gradRoundRect(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  vec2 g;
  if (max(q.x, q.y) > 0.0) {
    g = normalize(max(q, vec2(0.0)) + vec2(1e-6)); // corner arc or outside an edge
  } else {
    g = (q.x > q.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0); // nearest straight edge
  }
  return sign(p) * g;
}

void main() {
  vec2 fc = FlutterFragCoord().xy;
  vec2 halfSize = 0.5 * uSize / uDpr;
  vec2 p = (fc - 0.5 * uSize) / uDpr;              // logical px, origin at centre
  float r = min(uRadius, min(halfSize.x, halfSize.y));
  float dist = sdRoundRect(p, halfSize, r);

  if (dist > 1.0) { fragColor = vec4(tap(fc), 1.0); return; } // outside: pass through

  vec2  m   = gradRoundRect(p, halfSize, r);       // outward
  float B   = min(uBezel, min(halfSize.x, halfSize.y)); // capsule becomes a smooth dome
  float s   = clamp(-dist / max(B, 1e-4), 1e-4, 1.0);   // 0 at rim, 1 at flat top

  // --- bezel height profile: convex quarter-ellipse ---
  float arc   = sqrt(s * (2.0 - s));
  float z     = uThickness * arc;                        // height above backdrop
  float slope = (uThickness / B) * (1.0 - s) / arc;      // |dz/dd|

  // --- Snell refraction of a straight-down view ray ---
  vec3 N = normalize(vec3(m * slope, 1.0));              // tilts outward at the rim
  vec3 T = refract(vec3(0.0, 0.0, -1.0), N, 1.0 / uIor); // air -> glass
  vec2 shiftLogical = T.xy * (z / max(-T.z, 1e-4));      // points inward (-m)
  vec2 shift = shiftLogical * uStrength * uVisibility * uDpr; // device px

  // --- chromatic dispersion: one offset, three scales ---
  vec3 col;
  if (uDispersion > 0.0) {
    col.r = tap(fc + shift * (1.0 - 0.5 * uDispersion)).r;
    col.g = tap(fc + shift).g;
    col.b = tap(fc + shift * (1.0 + 0.5 * uDispersion)).b; // blue bends more
  } else {
    col = tap(fc + shift);
  }

  // --- face wash (tint) ---
  col = mix(col, uTint.rgb, uTint.a);

  // --- lighting from the same surface normal ---
  vec3 L = normalize(vec3(uLight, 0.75));
  vec3 V = vec3(0.0, 0.0, 1.0);
  vec3 H = normalize(L + V);
  float spec  = pow(max(dot(N, H), 0.0), 48.0);          // tight glint on the lit wall
  vec3 Hb = normalize(normalize(vec3(-uLight, 0.75)) + V);  // mirrored light for the opposite wall
  float specB = pow(max(dot(N, Hb), 0.0), 48.0);
  float fres  = pow(1.0 - max(N.z, 0.0), 3.0);           // Schlick-style rim term
  float light = (spec + 0.6 * specB) * uSpecular + fres * uRim;
  // Recolour rather than add pure white so glass over colour glints in that colour.
  col = mix(col, max(col * 2.5, vec3(0.6)), clamp(light * uVisibility, 0.0, 1.0));

  float alpha = 1.0 - smoothstep(-0.75, 0.75, dist);     // edge anti-aliasing
  fragColor = vec4(col * alpha, alpha);                  // premultiplied
}
```

Notes on that shader, all [PROPOSAL] unless a source is named:
- `refract()` on a GLSL normal is equivalent to the vector Snell formula in the cited derivation; the cited engine writes it out by hand.
- The opposite-wall glint term (a second Blinn-Phong lobe with the light mirrored) follows the cited package's observation that Apple's glint is on "the two walls facing along the light". The 0.6 weight on it is a proposal; the package says Apple's is "equally bright on both walls", so 1.0 is the Apple-accurate value.
- The straight-edge branch of the gradient has a seam along the interior diagonals where the nearest edge switches. The seam is invisible as long as displacement is zero there, i.e. keep `uBezel ≤ uRadius`. With iOS-like large radii (for example radius 28, bevel 20) that holds. *Observation, unverified:* in the cited engine's shader the gradient line `normalize(max(sign(p) * max(q, vec2(0.0)), vec2(1e-6)))` appears to clamp negative components away, which would break the left and top walls; I did not run it, so do not copy that line without testing.
- Alternative bezel profiles: a "convex squircle" profile `z(s) = T·(1 − (1 − s)^4)^(1/4)` gives a flatter top and a steeper wall (stronger edge shift, softer transition into the centre); a concave profile flips the sign of the slope so the shift points outward and the rim shows content from outside the shape. These follow from the same normal formula by replacing `z` and `slope` with the profile and its derivative. The squircle profile is my recollection of the kube.io article, which I could not open — unconfirmed.
- Set `filterQuality: FilterQuality.low` (bilinear) on `ImageFilter.shader`; the default `FilterQuality.none` will make refracted edges snap to pixels. The parameter and its default are in the read engine source; the visual consequence is corroborated by the package's "always sampled bilinearly" note.
- Frost: `ImageFilter.compose(outer: ImageFilter.shader(s), inner: ImageFilter.blur(sigmaX: σ, sigmaY: σ))`. Keep σ·dpr above about 6 device px (see section 6). The package changelog notes Impeller crops a backdrop blur to the needed area "only when the blur is the outermost filter", so a composed blur may blur more than the glass area; measure.
- Materialise in/out: animate `uVisibility` 0 → 1 instead of opacity, matching Apple's "modulating the light bending". [PROPOSAL] duration 250–350 ms with a critically damped spring.

**Starting parameter sets [PROPOSAL], logical px:**

| Surface | Radius | Bevel B | Thickness T | n | Strength | Dispersion | Frost σ | Tint (over black) |
|---|---|---|---|---|---|---|---|---|
| Top bar / bottom bar (capsule, 56–64 high) | half height | 16–20 | 20 | 1.5 | 4–6× physical (peak shift ≈ 16–24) | 0 to 0.15 | 6–8 | white 6–8% |
| Sheet (large) | 32–38 top corners | 20 | 20 | 1.5 | 3–4× | 0 | 16–20 | white 8–12%, more opaque per Apple's large-element rule |
| Small round button | half size | ≤ ¼ of short side | 12 | 1.5 | 3–4× | 0 | 4.5–7 | white 6% |

The "bevel ≤ ¼ of short side" rule and blur values come from the cited package fit; the rest are proposals.

**Dart wiring (untested):**

```dart
final program = await FragmentProgram.fromAsset('shaders/glass.frag'); // once, at startup
final shader = program.fragmentShader();
// uniform index 0,1 are the engine-set vec2; set the rest by name (3.47 API)
shader.getUniformFloat('uDpr').set(dpr);
// ...
ClipRSuperellipse( // or ClipRRect; clip MUST bound the filter
  borderRadius: BorderRadius.circular(28),
  child: BackdropFilter(
    filter: ImageFilter.shader(shader, filterQuality: FilterQuality.low),
    child: SizedBox(width: w, height: h, child: content),
  ),
);
```

`ClipRSuperellipse` exists as a widget in `flutter/flutter` master `widgets/basic.dart` (`class ClipRSuperellipse extends SingleChildRenderObjectWidget`) — confirmed in the verification pass; `Canvas.drawRSuperellipse` and `RSuperellipse` were confirmed in the engine source earlier.

### Gaps
- The kube.io article ("Liquid Glass in the Browser: Refraction with CSS and SVG") and Inigo Quilez's 2D distance-function reference could not be opened. The SDF formula is cited from a repository that uses it; the squircle and concave profiles are from memory.
- The exact fall-off curve, glint formula and colour model of `liquid_glass_renderer` were not read from its shader source — only the README description.
- No source gives Apple's true optical model; every model here is an approximation.
- None of the shader code above was compiled; uniform ordering and the named-uniform API must be checked against Flutter 3.47 on a device, on both Vulkan and GLES.

---

## 4. Depth without glass: making tiles on pure black read as raised objects

### Takeaway
On a #000000 background a drop shadow is invisible, so depth has to be built from *light*: a bright top rim, a top-to-bottom face gradient, a dark inner edge at the bottom, and optionally a faint coloured glow underneath. All of it can be drawn with gradients and strokes in a single `CustomPainter` with no offscreen layer, or in one cheap fragment shader that does not sample the backdrop.

### Cited Findings
- `saveLayer` "allocates an offscreen buffer" and "excessive calls to `saveLayer()` can cause jank"; widgets that may trigger it include `ShaderMask`, `ColorFilter`, `Chip`, and `Text` with an overflow shader; `Opacity` is expensive; "Clipping doesn't call `saveLayer()` (unless explicitly requested with `Clip.antiAliasWithSaveLayer`)… but clipping is still costly". — [Flutter performance best practices](https://docs.flutter.dev/perf/best-practices) (read at source)
- Expensive GPU workloads "might involve unnecessary calls to `saveLayer`, intersecting opacities with multiple objects, and clips or shadows in specific situations." "If it's a static scene that's being faded, rotated, or otherwise manipulated, a `RepaintBoundary` might help." "Caching an image with `RepaintBoundary` is good, when it makes sense." — [Flutter performance profiling](https://docs.flutter.dev/perf/ui-performance) (read at source)
- Measured cost of blurred shadows on a Pixel 10: glass shadows implemented as "`saveLayer` + `MaskFilter` blur per shape + dstOut punch" add about 75 mW of GPU power per shape. — [liquid_glass_renderer performance audit](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/tool/results/performance-audit.md)
- Apple reserves glass for the navigation layer and tells designers to use standard materials, fills and vibrancy in the content layer. — [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- A fragment shader can be used as a `Paint.shader` for any canvas draw (`drawRect`, `drawPath`), which does not involve a backdrop read. — [Flutter docs: fragment shaders](https://docs.flutter.dev/ui/design/graphics/fragment-shaders)

### Inferences (all [PROPOSAL]; no primary source prescribes these values)

**Layer recipe for a bento tile, lit from above, on #000.** Bottom to top:

| # | Layer | What it does | Starting values | Flutter build |
|---|---|---|---|---|
| 1 | Under-glow (optional, data colour) | Emissive halo that separates the tile from black and carries the user's colour | data colour at 10–18% alpha, blur σ 18–28, offset y +6..+10, inset 8–12 px so it only peeks out below | `canvas.drawRRect(rrect.shift(...).deflate(...), Paint()..maskFilter = MaskFilter.blur(BlurStyle.normal, σ))`; put inside a `RepaintBoundary` so the blur is rasterised once |
| 2 | Contact occlusion | A tight, slightly lighter-than-black "floor" line under the tile is impossible on true black; instead darken the *tile's own* bottom edge (layer 5) | — | — |
| 3 | Face fill | Vertical gradient: lighter top, darker bottom | top `#1C1C1E` → bottom `#0E0E10` (≈ 5–6% luminance drop) | `LinearGradient(begin: topCenter, end: bottomCenter)` in `drawRRect` |
| 4 | Top rim light | 1-px highlight following the top edge, fading down the sides | stroke width 1 logical px (use `1/dpr`×2 for hairline crispness), gradient white 22–28% at top → 4–6% at mid-height → 0% at bottom | `Paint()..style = stroke..shader = LinearGradient(...).createShader(rect)` on the same rounded shape, inset by half the stroke width |
| 5 | Bottom inner shadow | Makes the face look convex | black 35–50%, blur σ 6–10, offset y −3 (shadow comes from the bottom lip) | see inner-shadow method below |
| 6 | Specular sheen (optional, tilt-driven) | A soft radial highlight that slides with device tilt or finger position | radial gradient white 6–10% → 0%, radius 0.9× tile width, centre moves ±20% of tile size | `RadialGradient(center: Alignment(x, y))`, repaint only this layer from a `ValueListenable` |
| 7 | Content | Key figures in white, data in user colour | — | — |

**Cheap inner shadow without `saveLayer`.** Flutter's `BoxShadow` has no inset mode (from knowledge; not re-verified this session). Method: clip to the tile's rounded shape, then draw a *ring* that lies outside the shape with a blur mask so only the blurred spill lands inside:

```dart
canvas.save();
canvas.clipRRect(rrect);                                  // hard clip, no layer
final outer = rrect.inflate(blur * 3).shift(offset);
final hole  = rrect.shift(offset);
canvas.drawDRRect(outer, hole,
  Paint()..color = const Color(0x73000000)
         ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma));
canvas.restore();
```

One draw call, one clip, no offscreen buffer. `drawDRRect` and `MaskFilter.blur` exist in `dart:ui` (seen in the engine source).

**Cheaper still: gradients only.** A bottom-anchored `LinearGradient` from black 30% to transparent over the last 20–30% of the tile height approximates the inner shadow with zero blur. Use this tier on weak devices.

**One-shader tile (highest quality, still cheap).** A single fragment shader used as `Paint.shader` can compute the rounded-rect SDF once and derive rim light, face gradient, inner shadow and a tilt-driven specular from it in one pass, with no texture sampling at all. This is far cheaper than any glass because there is no backdrop copy; the cited audit found the backdrop copy and blur — not shader arithmetic — dominate cost. Pass light direction as a uniform so all tiles react to tilt by a uniform update with no rebuild.

**Parallax between layers.** Give the tile background, the content and the specular sheen different translation factors from the same tilt vector: background 0, content ±2–3 logical px, sheen ±12–20 px, under-glow ±4–6 px in the *opposite* direction. Keep content parallax ≤ 3 px so Arabic and Latin text stays crisp and does not shimmer.

**Pressed state.** Scale 0.97, rim light alpha ×0.6, face gradient flattened, under-glow σ reduced by ~30%; release with a spring (see section 5 values). This reads as the tile sinking toward the surface.

**Caching strategy.** Static layers 1–5 go in one `RepaintBoundary` per tile (rasterised once, re-used while scrolling); the animated sheen is a separate lightweight painter above it listening to a shared `ValueNotifier<Offset>` light vector so a tilt update repaints only the sheen, not the tile content.

**Right-to-left.** Light comes from above in both Arabic and English — do not mirror the light vector or parallax with `Directionality`. Only layout mirrors.

**Why not dark-grey "shadows".** On OLED, true black pixels are off; a blurred grey halo around every tile raises the black floor and looks like haze. Coloured, low-alpha under-glow on only a few hero tiles is the tasteful version.

### Gaps
- No primary source gives recommended alpha, blur or gradient values for raised tiles on pure black; every number in this section is a starting point to tune on a real OLED panel.
- I did not verify in this session that `BoxShadow` still lacks an inset option in Flutter 3.47.
- No measurement exists here for the cost of the one-shader tile versus the painter recipe on mid-range Android.

---

## 5. Tilt and device motion

### Takeaway
Drive one shared, smoothed light/tilt vector from the gyroscope (or accelerometer gravity) at about 50 Hz, clamp it to a few degrees of effect, feed it to shader uniforms and small translations, and switch the sensor off whenever the app is not in the foreground, the screen has no tilt-reactive surface, or the user has reduced motion on. Touch-driven tilt uses a perspective `Transform` with a spring back to rest.

### Cited Findings
- Apple: "in some cases, the lighting responds to device motion"; Reduce Motion "decreases the intensity of some effects and disables any elastic properties". — [WWDC25 219](https://developer.apple.com/videos/play/wwdc2025/219/) [READ]
- `sensors_plus` supports Android, iOS and web only — not macOS, Linux or Windows. It exposes accelerometer, user-accelerometer (gravity removed), gyroscope, magnetometer and barometer streams. It has no fused rotation-vector or gravity stream in the README. — [sensors_plus README](https://github.com/fluttercommunity/plus_plugins/blob/main/packages/sensors_plus/sensors_plus/README.md) [READ]
- Sampling constants in the plugin: `SensorInterval.normalInterval` = 200 ms, `uiInterval` = 66.667 ms, `gameInterval` = 20 ms, `fastestInterval` = 0. — [sensor_interval.dart](https://github.com/fluttercommunity/plus_plugins/blob/main/packages/sensors_plus/sensors_plus_platform_interface/lib/src/sensor_interval.dart) [READ]
- "On Android it is not guaranteed that events from sensors will arrive with specified sampling rate… In reality delay varies depending on Android version, device hardware and vendor's OS customisations." "Some low end or old Android devices don't have all sensors available… it is highly recommended to add onError()". — sensors_plus README [READ]
- iOS requires `NSMotionUsageDescription` in `Info.plist`; "not doing so will crash your app when it attempts to access motion data." — sensors_plus README [READ]
- Android: "Always make sure to disable sensors you don't need, especially when your activity is paused. Failing to do so can drain the battery in just a few hours. Note that the system will not disable sensors automatically when the screen turns off." The sampling period "is only a hint to the system. Events may be received faster or slower than the specified rate." Rates above 200 Hz need the `HIGH_SAMPLING_RATE_SENSORS` permission. — [Android SensorManager reference](https://developer.android.com/reference/android/hardware/SensorManager) [READ]
- Flutter accessibility flags: `MediaQuery.disableAnimationsOf(context)`; `ui.AccessibilityFeatures.disableAnimations`, `.reduceMotion`, `.highContrast`, `.invertColors`. The docs say: "When implementing custom explicit animations, you should check this property and adjust behavior accordingly (for example, by reducing duration or skipping non-essential animations when it is true)." — [media_query.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/media_query.dart), [window.dart](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/ui/window.dart) [READ, names only]
- In a backdrop-shader design, changing the light angle is "uniform-only"; it does not rebuild geometry or the backdrop layer. — [Liquid-Glass-Engine README](https://github.com/devfahim00/Liquid-Glass-Engine/blob/main/README.md) [READ]
- `liquid_glass_renderer` warns that animating blend-group *geometry* every frame "costs ~120 mW CPU and can miss 120 Hz" on a Pixel 10. — [performance audit](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/tool/results/performance-audit.md) [READ]

### Inferences (all [PROPOSAL])

**Sensor pipeline.**
1. Subscribe to the gyroscope at `SensorInterval.gameInterval` (20 ms ≈ 50 Hz). 50 Hz is enough because output is smoothed; `fastestInterval` wastes power.
2. Integrate angular velocity into a 2-D tilt estimate with a leak so it recentres: `tilt += ω · dt; tilt *= exp(−dt / τ)` with `τ` = 1.5–2.5 s. The leak makes "however the user is holding the phone" the neutral pose and hides gyro drift. (Alternative: low-pass the accelerometer for absolute gravity direction; steadier but noisier during walking.)
3. Clamp to ±0.35 rad (≈ ±20°) of input, map to a normalised vector in [−1, 1]².
4. Smooth on the UI thread with a spring per axis in a `Ticker`: stiffness 120–180, damping 20–26, mass 1. *Corrected in the verification pass:* this range is only near-critical if damping scales with stiffness — critical damping is 2·√(k·m) = 21.9 at k = 120 and 26.8 at k = 180, so the corners span damping ratio 0.75 (k 180, c 20: about 3% overshoot) to 1.19 (k 120, c 26: over-damped). For no overshoot pair them as k 120 / c 22 or k 180 / c 26–27. Or an exponential filter `v += (target − v) · (1 − exp(−dt / 0.08))` (80 ms time constant).
5. Dead zone: ignore |ω| < 0.02 rad/s so a phone on a table is perfectly still, which lets Flutter stop producing frames.
6. Publish one `ValueNotifier<Offset>` for the whole app. Consumers: glass shader `uLight` (rotate the light direction by ±15–25°), tile sheen centre (±20% of tile size), layer parallax (≤ 3 px content, ≤ 6 px glow).

**When to run it.**
- Start only when a tilt-reactive surface is visible; stop on `AppLifecycleState.paused`/`inactive`/`hidden`, when the route is covered, and after ~10 s with no meaningful motion (restart on next touch).
- Off entirely when `MediaQuery.disableAnimationsOf(context)` is true or `AccessibilityFeatures.reduceMotion` is set (the engine source documents `reduceMotion` as "Only supported on iOS", so on Android `disableAnimations` is the only signal — verification pass), when battery saver is on (needs a battery plugin; not researched), and on the low device tier.
- Provide an in-app switch ("Motion effects"). Apple's own material only uses motion-reactive light "in some cases" — restrict it to the bars' glint and at most one hero tile per screen.

**Frame cost.** A tilt update should cost a uniform write and a repaint of the glass layer and sheen layers only. Never rebuild widgets or change glass geometry from the sensor stream. While the phone is moving the app renders continuously (60/120 fps) — that, not the sensor, is the main battery cost — hence the dead zone and idle stop.

**Touch and pointer tilt (cards that lean toward the finger).**
```dart
final m = Matrix4.identity()
  ..setEntry(3, 2, 0.0012)        // perspective; 0.001–0.002 is the usual range
  ..rotateX(-dy * maxTilt)        // dy, dx = finger offset from centre, −1..1
  ..rotateY( dx * maxTilt);
Transform(transform: m, alignment: Alignment.center, child: tile);
```
- `maxTilt` 0.07–0.10 rad (4–6°) for bento tiles; up to 0.14 rad (8°) for one hero card. Larger angles distort text.
- Press: scale to 0.97 with a spring (stiffness ≈ 400, damping ≈ 30); release: return tilt and scale with a slightly under-damped spring (stiffness ≈ 260, damping ≈ 18–20) for one small overshoot. With reduced motion: no tilt, a 100–150 ms opacity/scale change only.
- Move the specular sheen toward the finger (same vector, opposite sign of the tilt) so the lit side is the raised side.
- Wrap the tile in a `RepaintBoundary` so the transform is applied to a cached layer and the content is not re-rasterised each frame (Flutter docs: a `RepaintBoundary` "might help" when a static scene is "faded, rotated, or otherwise manipulated").
- Desktop later: drive the same vector from `MouseRegion.onHover`; `sensors_plus` has no desktop support, so pointer is the only source there.

**RTL.** Physical tilt is not mirrored in Arabic. Only mirror anything derived from *layout* direction.

### Gaps
- No source found quantifies gyroscope or accelerometer power draw on current Android phones at 50 Hz; the Android docs give only the qualitative warning quoted above.
- The exact current stream function names in `sensors_plus` (for example `gyroscopeEventStream(samplingPeriod: …)`) were not confirmed; the README shows both older getters (`gyroscopeEvents`) and a call form with `samplingPeriod`. Check the package's API docs for the installed version. *Verification pass:* `sensors_plus.dart` on `main` defines `gyroscopeEventStream({Duration samplingPeriod})` (likewise `accelerometerEventStream`, `userAccelerometerEventStream`, `magnetometerEventStream`, `barometerEventStream`); the getters such as `gyroscopeEvents` are marked `@Deprecated('Use gyroscopeEventStream() instead.')`.
- ~~Whether `AccessibilityFeatures.reduceMotion` is populated on Android was not read.~~ Resolved in the verification pass: `window.dart` documents `reduceMotion` as "Only supported on iOS". Use `disableAnimations` on Android.
- Spring constants and angles are proposals; Apple publishes none for Liquid Glass.
- MIUI/HyperOS and One UI specifics (sensor batching, background throttling) were not researched.

---

## 6. Performance on Impeller: budgets, layering, shader jank, how much glass is safe, fallbacks

### Takeaway
The unit of cost is the backdrop *capture*, not the glass widget: on Impeller every independent `BackdropFilter` copies the whole render pass behind it, usually the full screen. Budget one capture per frame in steady state (top and bottom bar sharing it), allow a second only while a sheet is open, keep blur radii in Impeller's cheap range, and have a tier that does not sample the backdrop at all — on a pure-black UI that tier is nearly indistinguishable whenever nothing colourful is behind the bar.

### Cited Findings

**Frame budgets [READ]**
- "To achieve the 60fps, each frame must render approximately every 16ms". — [Flutter performance profiling](https://docs.flutter.dev/perf/ui-performance)
- "you have 16ms for building, and 16ms for rendering on a 60Hz display… built in 8ms or less, and rendered in 8ms or less, for a total of 16ms or less." "As 120fps devices become more widely available, you'll want to render frames in under 8ms (total)". Measure in profile mode on a real device. — [Flutter performance best practices](https://docs.flutter.dev/perf/best-practices)

**Cost of backdrop filters (Pixel 10, Impeller/Vulkan, 120 Hz, GPU power rail) [READ]**
- "every independent `BackdropFilter` costs ~115 mW just for Impeller's full-screen readback. A plain `BackdropFilter(blur σ7)` is ≈165 mW/element, FakeGlass ≈230, real glass ≈335." — [liquid_glass_renderer performance audit](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/tool/results/performance-audit.md)
- "Layers that share one `BackdropGroup` / `BackdropKey` pay the readback once (two real layers 797 → 688 mW; two plain blurs 426 → 312)." — same
- "Readbacks are full-screen regardless of shape size". — same
- "Glass shadows add ~75 mW per shape (`saveLayer` + punch)." — same
- Blur size: "σ≤4 disables Impeller's downsample and costs more than σ7; σ20 costs ~3× σ7." README: Impeller "only starts downsampling above roughly 5.8 device pixels". — same, and [README](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/README.md)
- "FakeGlass is not a power tier on Android (same readback and blur as real glass); the only real tier is not sampling the backdrop at all." — same
- "Continuously animating blend-group geometry costs ~120 mW CPU and can miss 120 Hz." — same
- Real app scroll (ClickUp Inbox) on the Pixel 10: "glass OFF 88 / FAKE 224 / REAL 247 mW GPU, with CPU ≈1.34 W in every state." — same
- iPhone 15 (A16, 60 Hz): fake glass 6.5 ms GPU per frame, real glass 8.5 ms; "real glass costs about 2 ms more GPU per 60 Hz frame than fake glass". — same
- macOS/Metal: sixteen shapes in one layer ≈ 1.59 ms raster p95 and ≈ 386 MB; sixteen independent animated layers ≈ 6.57 ms raster p95 and ≈ 588 MB peak. — same
- Shader arithmetic is not the lever: precision and `pow` changes "moved every scenario by less than run noise". — same
- First use: "Shaders and the GPU pipeline load on first use, so the first glass on screen paints `FakeGlass` for a frame or two"; `await LiquidGlass.precache()` before `runApp` "trades startup time for having glass resources ready… It does not eliminate all first-use GPU work". — [README](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/README.md)

**Impeller and shader compilation [READ]**
- "Impeller compiles all shaders and reflection offline at build time. It builds all pipeline state objects upfront." — [Impeller page](https://docs.flutter.dev/perf/impeller)
- "Do you see noticeable jank on your mobile app, but only on the first run of an animation? To avoid this, make sure you're using Flutter's default graphic renderer, Impeller." — [Improving rendering performance](https://docs.flutter.dev/perf/rendering-performance)
- App fragment shaders are compiled by the Flutter tool at build time and shipped as assets; they are loaded asynchronously with `FragmentProgram.fromAsset`. — [Flutter docs: fragment shaders](https://docs.flutter.dev/ui/design/graphics/fragment-shaders)

**Layering tools [READ]**
- `BackdropGroup` / `BackdropFilter.grouped` share one backdrop capture; identical filters collapse into one pass; overlapping filters must not share a key. — [basic.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/widgets/basic.dart)
- Always bound a `BackdropFilter` with a clip; unclipped, it applies to the whole screen. — [Flutter docs: fragment shaders](https://docs.flutter.dev/ui/design/graphics/fragment-shaders)
- If you only need to blur a known child (not what is behind), `ImageFiltered` is "both easier to use and less expensive than `BackdropFilter`". — basic.dart
- `ui.FrameTiming` exposes `buildDuration` and `rasterDuration` per frame. — [platform_dispatcher.dart](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/ui/platform_dispatcher.dart)

**Device capability signals**
- `ImageFilter.isShaderFilterSupported` returns whether Impeller is active. [READ] — [painting.dart](https://github.com/flutter/flutter/blob/master/engine/src/flutter/lib/ui/painting.dart)
- Android `ActivityManager.isLowRamDevice()` "generally means something in the class of a 512MB device"; Android "performance class" (`Build.VERSION.MEDIA_PERFORMANCE_CLASS`, Jetpack Core Performance) is a media-capability ranking; Jetpack's `DefaultDevicePerformance.mediaPerformanceClass` returns **0** on devices that declare none (non-zero values are the SDK level of the class met, 31 = Android 12 being the lowest level commonly declared). *Corrected in the verification pass: the earlier text said it "returns an Android-12-level default", which is wrong — treat 0/undefined as the lowest tier.* [SNIPPET] — [Android performance class](https://developer.android.com/topic/performance/performance-class), [ActivityManagerCompat](https://developer.android.com/reference/androidx/core/app/ActivityManagerCompat)
- The engine logs which backend it chose ("…falling back to OpenGLES."). [READ] — [android_context_dynamic_impeller.cc](https://github.com/flutter/flutter/blob/master/engine/src/flutter/shell/platform/android/android_context_dynamic_impeller.cc)

### Inferences

**Budget table.** Arithmetic from refresh rate: 60 Hz = 16.7 ms per frame, 120 Hz = 8.3 ms. [PROPOSAL] working targets, measured in profile mode with the performance overlay / DevTools on the slowest target phone:

| Display | Whole frame | UI thread (build+layout+paint) | Raster thread | Of which glass |
|---|---|---|---|---|
| 60 Hz | 16.7 ms | ≤ 6 ms | ≤ 8 ms | ≤ 3–4 ms |
| 120 Hz | 8.3 ms | ≤ 3 ms | ≤ 4 ms | ≤ 1.5–2 ms |

The "of which glass" column is anchored loosely on the one comparable measurement found: about 2 ms extra GPU per frame for real over fake glass on an A16 at 60 Hz. A mid-range Android GPU is several times slower than an A16; expect proportionally more. On many mid-range Redmi/Samsung panels the realistic target is a locked 60 Hz, or 90/120 Hz only on idle screens.

**How many glass surfaces are safe on mid-range Android.** No source measured a mid-range phone, so this is a reasoned rule, not a measurement:
- **Steady state: one backdrop capture.** Top bar and bottom bar live in the same `BackdropGroup` (or the same package layer) so they share one capture. They do not overlap, which is the condition for sharing.
- **Transient: two captures.** A sheet overlaps the bars, so it needs its own capture. While the sheet is open, hide or solidify the bottom bar underneath it to return to one capture where possible.
- **Never** per-tile, per-list-item or per-chip backdrop filters. Tiles use the non-glass recipe in section 4.
- Buttons inside a glass bar are fills and vibrancy on the bar, not glass on glass (also Apple's rule).
- Exterior glass shadows: at most one per glass surface, and none on pure black where they are invisible anyway — saves the measured per-shadow layer cost.
- Blur σ: choose so that `σ × devicePixelRatio ≥ 6` device px and prefer σ ≈ 7 over σ ≈ 20 for the bars; reserve the large blur for sheets.
- Dispersion: off (1 tap) by default; on (3 taps) only on the flagship tier.

**Pure-black shortcut.** Over a black background with nothing scrolled beneath, a glass bar renders as black plus tint plus rim light. Disable the backdrop filter (use `BackdropFilter.enabled: false` or swap to an opaque painter with the same rim/glint) while the scroll offset is 0 for the top bar, and whenever the content behind the bottom bar is static black. Re-enable as content scrolls under. The package documents the same idea: "A layer whose shapes are all invisible stops sampling the backdrop."

**RepaintBoundary strategy.**
- One around the scrolling content (so bar repaints do not re-record it) and one around each bar's *children* (icons, labels).
- One per bento tile for the static lighting layers; animated sheen and timers in their own small boundaries so a ticking timer repaints only its digits.
- Do not expect a `RepaintBoundary` to cache glass: the backdrop filter must re-run every frame in which what is behind it changes (inference from how backdrop capture works; the package audit shows per-frame readback cost while scrolling).
- Avoid `Opacity`/`FadeTransition` directly around a backdrop filter; animate a shader uniform instead (package README: fading with `Opacity` between layer and shapes "only fades the children").

**Shader jank.** Impeller removes runtime *compilation* of engine shaders, but the first use of an app shader still pays asset load and pipeline creation. Load every `FragmentProgram` during the splash (`await FragmentProgram.fromAsset(...)` for each), and draw each glass type once offscreen or at alpha 0 on the first frame. Packages expose this as `LiquidGlass.precache()` / `LiquidGlassWidgets.initialize()` / `OCLiquidGlassGroup.precacheShader()`.

**Tiers and detection [PROPOSAL].**

| Tier | Looks like | Backdrop captures | When |
|---|---|---|---|
| A — full | Refraction + frost + glint + optional dispersion, tilt light | 1 (2 with sheet) | Impeller on Vulkan/Metal and rolling raster p90 comfortably inside budget |
| B — frosted | `BackdropFilter` blur σ≈7 + tint + painted rim/glint, no refraction | 1 (2 with sheet) | Shader filter unsupported or misrendering; note this saves only part of the cost (165 vs 335 mW per element on the Pixel 10) |
| C — solid | Opaque near-black surface (#0E0E10–#1C1C1E gradient) + the same painted rim light and glint; no backdrop sampling | 0 | Low-RAM device, GLES backend with poor timings, battery saver, Reduce Transparency / high-contrast, or user choice |

Detection order at startup and at runtime:
1. `ImageFilter.isShaderFilterSupported` false (Skia, web) → B or C.
2. Try constructing the filter in a `try/catch` (live probe, as the cited engine does) → on failure B.
3. Static hints via a small platform channel or a device-info plugin: `isLowRamDevice`, total RAM (for example < 4 GB → start at C; 4–6 GB → start at B), Android API level, and the SoC/board string to recognise the engine's GLES-fallback families (start GLES devices at B and promote only if timings allow). Thresholds are proposals.
4. Runtime governor: register `SchedulerBinding.instance.addTimingsCallback`, keep a rolling window of ~120 frames of `rasterDuration` *while content is scrolling under glass*; if p90 exceeds ~75% of the frame interval (≈ 12 ms at 60 Hz, ≈ 6 ms at 120 Hz) for two consecutive windows, drop one tier and persist the decision per device; never auto-promote within a session (avoids oscillation). `liquid_glass_widgets` ships something of this kind (`GlassAdaptiveScope(adaptiveQuality: true)`).
5. Honour accessibility: `MediaQuery.highContrastOf(context)` → tier C with a contrasting 1-px border (Apple's Increase Contrast behaviour); reduced motion → no tilt, no elastic stretch.
6. Expose the tier as a user setting ("Glass: Clear / Frosted / Solid"), mirroring Apple's own slider.

**Test matrix [PROPOSAL].** At minimum: one Snapdragon mid-range on Vulkan (Redmi Note class), one MediaTek device with vendor API < 31 (forced GLES), one Samsung with an Exynos on the engine's skip-list (forced GLES) and one recent Samsung A-series on Vulkan; plus the Android emulator, which is always GLES per the engine source. Check for the upside-down-backdrop bug (missing y-flip) and for half-covered rectangles (the Mali ternary bug class) on each.

### Gaps
- **No measured data for mid-range Android** (Xiaomi/Redmi, Samsung A-series) was found for any glass implementation. Every Android number above is from a Pixel 10. The "one capture steady, two transient" rule and all thresholds must be validated on the owner's target phones.
- Milliwatt figures are GPU-rail power on one device; they are not frame times and do not transfer directly to other GPUs.
- I found no official Flutter statement of BackdropFilter cost in milliseconds, and no official guidance on a maximum number of backdrop filters.
- Whether `device_info_plus` exposes `isLowRamDevice`, total RAM or the SoC name in its current version was not confirmed; a platform channel may be needed.
- Whether `BackdropFilter.enabled: false` skips the capture entirely on Impeller was not verified in the engine; the parameter exists in the widget source.
- The current state of Impeller OpenGL ES stability on Redmi devices is uncertain: flutter/flutter#177873 (open, with November 2026 reports on Redmi Note 13/14) concerns vector-graphics corruption and stalls after Vulkan fallback. I found no issue specifically about `ImageFilter.shader` on GLES, which is absence of evidence only.
- Battery-saver detection, thermal throttling behaviour (the audit had to gate runs on thermal status) and HyperOS/One UI specifics were not researched.
- `docs.flutter.dev` and `api.flutter.dev` were unreachable directly; quoted text comes from the repositories that generate those pages and could differ slightly from the published stable-channel pages.

---

## Verification pass

Done 28 December 2026 by a second reviewer who tried to refute the claims an engineer would build on directly. Status meanings: **confirmed on page** = the text or value was read on the source page or its raw repository file in this pass; **confirmed by snippet** = seen only in a web-search result summary; **corrected** = the notes were wrong or imprecise and were edited above; **unverified** = could not be checked. In this pass `raw.githubusercontent.com`, `pub.dev` (API and pages), `developer.android.com` and `developer.apple.com` were reachable; `github.com` issue pages and the GitHub API were not.

| # | Claim | Status | Source |
|---|---|---|---|
| 1 | `sensors_plus` `SensorInterval`: `normalInterval` 200 ms, `uiInterval` 66.667 ms, `gameInterval` 20 ms, `fastestInterval` 0 | confirmed on page | https://raw.githubusercontent.com/fluttercommunity/plus_plugins/main/packages/sensors_plus/sensors_plus_platform_interface/lib/src/sensor_interval.dart |
| 2 | `sensors_plus` supports Android, iOS and web only (README table marks macOS, Linux, Windows ❌; pubspec registers only android/ios/web); `NSMotionUsageDescription` is required on iOS; sampling rate cannot be set on web | confirmed on page | https://raw.githubusercontent.com/fluttercommunity/plus_plugins/main/packages/sensors_plus/sensors_plus/README.md |
| 3 | Current stream function is `gyroscopeEventStream(samplingPeriod: …)`; `gyroscopeEvents` getter is deprecated (was a Gap in section 5) | confirmed on page (gap closed, text amended) | https://raw.githubusercontent.com/fluttercommunity/plus_plugins/main/packages/sensors_plus/sensors_plus/lib/sensors_plus.dart |
| 4 | `ImageFilter.shader(FragmentShader shader, {FilterQuality filterQuality = FilterQuality.none})`; throws `UnsupportedError('ImageFilter.shader only supported with Impeller rendering engine.')`; runtime check `ImageFilter.isShaderFilterSupported` (returns whether Impeller is enabled) | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/engine/src/flutter/lib/ui/painting.dart |
| 5 | Impeller OpenGL ES backend has a reversed y-axis; macro `IMPELLER_TARGET_OPENGLES` | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/engine/src/flutter/lib/ui/painting.dart |
| 6 | Named-uniform API `getUniformFloat` / `getUniformVec2/3/4` / `getImageSampler`; uninitialised floats default to `0.0`; first `sampler2D` and first `vec2` are engine-set; unclipped `BackdropFilter` applies to the whole screen | confirmed on page | https://raw.githubusercontent.com/flutter/website/main/sites/docs/src/content/ui/design/graphics/fragment-shaders.md |
| 7 | Impeller: only renderer on iOS; default on Android API 29+ with fallback to OpenGL; desktop (macOS, Windows, Linux) "available and enabled by default as of Flutter 3.47"; web uses Skia | confirmed on page | https://raw.githubusercontent.com/flutter/website/main/sites/docs/src/content/perf/impeller.md |
| 8 | Android Vulkan skip rules: emulators, Huawei, MediaTek with **vendor** API level < 31 (`kMinimumAndroidApiLevelForMediaTekVulkan = 31`), and board list `exynos7870, 7880, 7872, 7884, 7885, 7904, 8890, 8895, 9609, 9610, 9611, 9810, 9820, 9825`, `rk30sdk`; log text "falling back to OpenGLES." Vulkan needs Vulkan 1.1 and API 29 | confirmed on page | https://raw.githubusercontent.com/flutter/flutter/master/engine/src/flutter/shell/platform/android/android_context_dynamic_impeller.cc and https://raw.githubusercontent.com/flutter/flutter/master/docs/engine/impeller/docs/android.md |
| 9 | `BackdropGroup`, `BackdropFilter.grouped`, `backdropGroupKey`, `BackdropFilter.enabled` (default `true`) exist; "Sharing a backdrop filter layer will improve the performance…"; overlapping filters must not share a key; `ClipRSuperellipse` widget exists | confirmed on page (the "assumed" note on `ClipRSuperellipse` in section 3 amended) | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/basic.dart |
| 10 | `liquid_glass_renderer` is `1.0.0-dev.3` (published 27 Nov 2026), no stable release on pub.dev, previous line ends at `0.2.0-dev.4`, requires Flutter ≥ 3.47.0; Flutter GPU switches `--enable-flutter-gpu`, `FLTEnableFlutterGPU`, `io.flutter.embedding.android.EnableFlutterGPU`; at most 16 shapes per layer; default `blend` 20; tested on iOS, Android, macOS | confirmed on page | https://pub.dev/api/packages/liquid_glass_renderer and https://raw.githubusercontent.com/whynotmake-it/flutter_liquid_glass/main/packages/liquid_glass_renderer/README.md |
| 11 | Package-fitted iOS 27 numbers: regular blur 4.5 / 6.9 / 18.7 pt and clear blur 0.35 / 1.28 / 16.4 pt at slider 0 / 0.5 / 1; glint 1.2 pt "equally bright on both walls"; dark border 0.75 pt; bevel ≤ ¼ of short side; dispersion `1 ± dispersion/2`; Impeller starts downsampling "above roughly 5.8 device pixels" | confirmed on page | https://raw.githubusercontent.com/whynotmake-it/flutter_liquid_glass/main/packages/liquid_glass_renderer/README.md |
| 12 | Pixel 10 power audit: ~115 mW per independent `BackdropFilter` readback; blur σ7 ≈ 165, FakeGlass ≈ 230, real glass ≈ 335 mW/element; shared group 797 → 688 and 426 → 312 mW; shadows ~75 mW per shape; σ≤4 costs more than σ7, σ20 ≈ 3× σ7; ~120 mW CPU for animated blend geometry; ClickUp scroll 88 / 224 / 247 mW; iPhone 15 (A16, 60 Hz) 6.5 vs 8.5 ms GPU per frame; macOS 1.59 ms / 386 MB vs 6.57 ms / 588 MB | confirmed on page | https://raw.githubusercontent.com/whynotmake-it/flutter_liquid_glass/main/packages/liquid_glass_renderer/example/tool/results/performance-audit.md |
| 13 | `liquid_glass_widgets` 1.35.0, published 28 Dec 2026, Flutter ≥ 3.41.0, only dependency is `flutter` | confirmed on page (pub.dev API). Its tier names, platform table and iPhone 16 Pro benchmark were **not** re-checked | https://pub.dev/api/packages/liquid_glass_widgets |
| 14 | `oc_liquid_glass` 0.3.0 (published 25 Jun 2026); "Works only on platforms that support Impeller engine"; grouped shapes limited to 4 per group; `OCLiquidGlassGroup.precacheShader()` | confirmed on page | https://pub.dev/packages/oc_liquid_glass |
| 15 | `Liquid-Glass-Engine`: Flutter ≥ 3.27; defaults thickness 20, bezel width 26, IOR 1.5, refraction strength 22, light angle 135°; shader uses `normalize(vec3(uLight, 0.75))`, exponent 48, dispersion scales `1 − 0.10·ca` / `1 + 0.14·ca`; `Δ_max = 3.8166 px` at `s = 0.1311`, rim limit 1.118; numbers produced on an x64 dev container | confirmed on page | https://raw.githubusercontent.com/devfahim00/Liquid-Glass-Engine/main/README.md , https://raw.githubusercontent.com/devfahim00/Liquid-Glass-Engine/main/docs/PERFORMANCE.md , https://raw.githubusercontent.com/devfahim00/Liquid-Glass-Engine/main/packages/liquid_glass_engine/shaders/liquid_glass.frag |
| 16 | Android `SensorManager`: unused sensors "can drain the battery in just a few hours"; the system does not disable sensors on screen-off; sampling period "is only a hint to the system"; rates above 200 Hz need `HIGH_SAMPLING_RATE_SENSORS` | confirmed on page | https://developer.android.com/reference/android/hardware/SensorManager |
| 17 | Flutter accessibility flags `MediaQuery.disableAnimationsOf`, `MediaQuery.highContrastOf`, `AccessibilityFeatures.disableAnimations` / `.reduceMotion` / `.highContrast` / `.invertColors`, and the quoted "custom explicit animations" sentence. Extra finding: `reduceMotion` is documented "Only supported on iOS" | confirmed on page (Gap in section 5 closed, text amended) | https://raw.githubusercontent.com/flutter/flutter/master/packages/flutter/lib/src/widgets/media_query.dart and https://raw.githubusercontent.com/flutter/flutter/master/engine/src/flutter/lib/ui/window.dart |
| 18 | HIG: "consider adding a dark dimming layer of 35% opacity"; Materials change log has June 9, 2025 and September 9, 2025 as its latest entries | confirmed on page (page data JSON) | https://developer.apple.com/tutorials/data/design/human-interface-guidelines/materials.json |
| 19 | WWDC25 219 quotes: lensing; "in some cases, the lighting responds to device motion"; Regular and Clear "should never be mixed"; "always avoid glass on glass"; Reduce Transparency / Increase Contrast / Reduce Motion behaviour; adaptive shadow | confirmed on page (transcript; the talk says "Reduced Transparency", "Increased contrast", "Reduced Motion") | https://developer.apple.com/videos/play/wwdc2025/219/ |
| 20 | iOS 26.1 added a two-option Clear / Tinted setting (Settings > Display & Brightness > Liquid Glass); Tinted "increases opacity and adds more contrast" | confirmed by snippet | https://www.macrumors.com/2025/10/20/ios-26-1-transparency-option-liquid-glass/ , https://www.engadget.com/mobile/smartphones/how-to-adjust-the-liquid-glass-effect-in-ios-261-203634681.html |
| 21 | iOS 27 replaced it with a slider at Settings > Appearance > Liquid Glass (left = clearer, right = more tinted) | confirmed by snippet for the location; slider's existence confirmed on page in the package README | https://www.tomsguide.com/phones/iphones/ios-27-has-a-hidden-liquid-glass-slider-here-is-how-to-find-and-use-it , https://raw.githubusercontent.com/whynotmake-it/flutter_liquid_glass/main/packages/liquid_glass_renderer/README.md |
| 22 | Android performance class "returns an Android-12-level default on devices that declare none" | **corrected** — `DefaultDevicePerformance.mediaPerformanceClass` is "the media performance class of the device or 0 if none" (by snippet); the performance-class guide's own sample treats "undefined" as the lowest branch (on page). Section 6 edited | https://developer.android.com/reference/kotlin/androidx/core/performance/DefaultDevicePerformance , https://developer.android.com/topic/performance/performance-class |
| 23 | `ActivityManager.isLowRamDevice()` "generally means something in the class of a 512MB device" | confirmed by snippet | https://developer.android.com/reference/androidx/core/app/ActivityManagerCompat |
| 24 | Tilt-smoothing spring "stiffness 120–180, damping 20–26, mass 1 (near-critical, no visible overshoot)" [PROPOSAL] | **corrected** by arithmetic — critical damping 2·√(k·m) is 21.9 at k 120 and 26.8 at k 180, so the stated range spans damping ratio 0.75–1.19; pairing guidance added in section 5. Not a sourced value | arithmetic only (no source) |
| 25 | flutter/flutter#177873 is titled "[Android][Impeller-OpenGL ES] SVG and VG rendering crash or corruption after Vulkan fallback" | title confirmed by snippet. **Unverified:** that it is still open and has 2026 reports from Redmi Note 13 / Note 14 5G — the snippet named only Redmi Note 11 and Oppo A3s (the original report), and the issue page could not be opened | https://github.com/flutter/flutter/issues/177873 |

Other arithmetic checked and left unchanged: ±0.35 rad ≈ ±20.1°; 0.07–0.10 rad ≈ 4.0–5.7°; 0.14 rad ≈ 8.0°; `gameInterval` 20 ms = 50 Hz; 75% of the frame interval = 12.5 ms at 60 Hz and 6.25 ms at 120 Hz. The press spring (400 / 30, damping ratio 0.75) and release spring (260 / 18–20, damping ratio 0.56–0.62, roughly 8–12% overshoot) are proposals with no source; whether a 8–12% overshoot counts as "one small overshoot" is a taste call to settle on a device.

**Still unverified after this pass**

- Current state and 2026 device reports of flutter/flutter#177873 (row 25), and the flutter/flutter#190809 desktop crash mention.
- `liquid_glass_widgets` quality-tier names, platform table, `GlassAdaptiveScope(adaptiveQuality: true)` and its iPhone 16 Pro benchmark (only version, date, Flutter constraint and dependencies were re-checked).
- Apple's own wording for the iOS 27 slider ("exceptional readability with more uniform refraction and improved contrast") and any Apple primary page for iOS 26.1 / 27 — rows 20 and 21 rest on press snippets.
- Rows 22 and 23 (Android reference text) rest on search snippets, not on the reference pages themselves.
- Whether Flutter GPU works on Impeller OpenGL ES, and whether `BackdropFilter.enabled: false` skips the backdrop capture on Impeller (parameter confirmed, behaviour not).
- All [PROPOSAL] values (spring constants, angles, alphas, blur sigmas, budgets, RAM thresholds) — they have no source to check against and need device testing. No code was compiled in this pass either.
