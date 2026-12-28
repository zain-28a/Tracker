# Verified state on Flutter 3.47.x of the blur + fragment-shader backdrop path and of 120 Hz on Android (Vulkan and OpenGL ES)

How to read the evidence labels in this note:

- **[source@3.47.9]**: read in this session in a checkout of the `3.47.9` tag of flutter/flutter (commit `c197ca5199`, dated 29 Oct 2026), the last 3.47 patch. Links point at the same file on that tag.
- **[page]**: read on the source page itself in this session (GitHub issue or PR, Android documentation).
- **[snippet]**: seen only in a search-result summary; not read on the page.
- **[memory]**: from general knowledge of phone hardware, not checked against any source in this session.

Two facts that frame everything below:

- `3.47.9` is the newest 3.47 tag; tags `3.50.0` to `3.50.4` exist, and `3.50.4` is dated 18 Dec 2026 — [flutter/flutter tags](https://github.com/flutter/flutter/tags) (read with `git ls-remote`). So 3.47 is no longer the newest stable line.
- `docs.flutter.dev` could not be reached from this environment, so the official Impeller page was not read. Every Impeller-on-Android statement below comes from engine source, not from the documentation page.

## 1. Issues #194832, #196728, PR #199180 and #199216: measured frame times, affected versions, fix status, workaround

### Takeaway
The regression is real, open, rated P1, and not fixed in any release: the code that causes it is byte-identical in 3.47.9 and 3.50.4, and both fix PRs (#199180, #199181) were still drafts against master on 24 Dec 2026 with no cherry-pick request. The "7–8 ms to over 20 ms" figure is the reporter's own app with no device named; the reporter's minimal reproduction shows only 1–2 ms, and no workaround is documented.

### Cited Findings

**#194832 (the shader-over-blur regression)**
- Title: "Impeller: Severe Performance Regression in ImageFilter.compose with Shared Backdrops: Re-rasterization Ignores Clip Bounds (#181743)". Open, opened 20 Oct 2026, labels include P1, `c: performance`, `e: impeller`, `team-engine` [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- Version table given by the reporter: 3.41.0–3.41.2 work correctly; 3.41.3–3.41.9 affected (cherry-pick); 3.44.x affected; 3.47.x affected, "tested through 3.47.7" [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- Frame times given by the reporter, with blur: about 7–8 ms on 3.41.2, "over 20 ms" on 3.47.x. No device or GPU is named; the page lists only "Android Vulkan/GLES and iOS Metal", and the Flutter Doctor and log sections are unfilled [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- The reporter's minimal reproduction (without the `liquid_glass_easy` package) "shows only a 1–2 ms difference" (22 Oct 2026) [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- The affected pattern is exactly the one the glass note recommends: a `BackdropGroup` with a shared key and one clipped `BackdropFilter` per element using `ImageFilter.compose(outer: ImageFilter.shader(...), inner: ImageFilter.blur(...))`, with a separate `FragmentShader` per element [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- Cause as described on the issue: PR #181743 added padding around the re-rasterized shader input, so the texture now spans from the render-pass origin to the clip's bottom-right corner and the cost grows with the element's position on screen. A second analysis (Ahmadre, 22 Dec 2026) adds that the blur under the shader is computed for the whole screen [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- The 3.47.9 source matches that description: when the input snapshot needs re-rasterizing, `RuntimeEffectFilterContents` returns coverage `Rect::MakeLTRB(entity_offset.x, entity_offset.y, coverage.GetRight(), coverage.GetBottom())`, where `coverage` is the whole input's coverage [source@3.47.9] — [runtime_effect_filter_contents.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/entity/contents/filters/runtime_effect_filter_contents.cc)
- That file has no differences between tags 3.47.9 and 3.50.4 (`git diff 3.47.9 3.50.4` is empty for it) — [3.47.9](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/entity/contents/filters/runtime_effect_filter_contents.cc); [3.50.4](https://github.com/flutter/flutter/blob/3.50.4/engine/src/flutter/impeller/entity/contents/filters/runtime_effect_filter_contents.cc)
- Workaround: none. The reporter fixed a *visual* fault by adjusting shader coordinates but states the performance loss cannot be restored from Dart or shader code alone [page] — [#194832](https://github.com/flutter/flutter/issues/194832)
- Only one Flutter team member has commented (gaaclarke, 26 Oct 2026): he has asked in another PR for a new API giving shaders "the unclipped coordinates space instead of artificially adding padding to the input texture", which "may solve this situation or we need something similar here" [page] — [#194832](https://github.com/flutter/flutter/issues/194832)

**PR #199180 and PR #199181 (the proposed fixes)**
- #199180 "[Impeller] Don't blur the whole screen under a shader filter": Draft, not merged, opened 22 Dec 2026 by Ahmadre against `master`, no cherry-pick request. It passes the clip to the blur as its coverage limit [page] — [PR #199180](https://github.com/flutter/flutter/pull/199180)
- #199180 measurements are GPU time relative to today on a Mac (M5 Pro, Metal, 1179 × 2556 px, 180 × 180 px button, sigma 12 px): six glass buttons in a `BackdropGroup` 59 %; one glass button 68 %; glass tab bar at the bottom 72 %; same-filter group 67 % [page] — [PR #199180](https://github.com/flutter/flutter/pull/199180)
- #199181 "[Impeller] Only rasterize the clip for shaders that use FlutterContentCoord()": Draft, open, same author and date. Relative GPU time alone / combined with #199180: six buttons in a group 69 % / 34 %; one button 79 % / 54 %; bottom tab bar 80 % / 55 %. Texture memory for six buttons: 58 MB to 18 MB, or 8 MB with both. The page states "Not measured on a phone" [page] — [PR #199181](https://github.com/flutter/flutter/pull/199181)
- #199181 depends on new shader functions `FlutterContentCoords()` / `FlutterContentSize()` (from #198490); a shader must be rewritten to use them to get the smaller texture [page] — [PR #199181](https://github.com/flutter/flutter/pull/199181)
- No `FlutterContentCoord` symbol exists in the Impeller sources at tag 3.47.9 (searched `.glsl` and `.h` under `impeller/`) [source@3.47.9] — [impeller at 3.47.9](https://github.com/flutter/flutter/tree/3.47.9/engine/src/flutter/impeller)
- Both PRs were reviewed and given "LGTM" on 24 Dec 2026 by mohamedalsamrai, shown as Contributor; no Flutter team approval is shown. The author says they are drafts "because of the limit of two open PRs" [page] — [PR #199180](https://github.com/flutter/flutter/pull/199180); [#194832](https://github.com/flutter/flutter/issues/194832)

**#196728 (a different, smaller compose cost)**
- Title: "[Impeller] Backdrop `ImageFilter.compose(outer: ColorFilter, inner: blur)` costs more GPU time than the same picture composed the other way round…". Open, P2, opened 16 Nov 2026, label "found in release: 3.47"; tested on 3.47.9; reporter says the code is unchanged in 3.50.0 and master [page] — [#196728](https://github.com/flutter/flutter/issues/196728)
- Measured on an OPPO CPH2841 (Snapdragon SM8850, Adreno 840, 1440 × 3168, 60 Hz, Impeller Vulkan, profile build), six 80 × 80 panels in one `BackdropGroup`, GPU time p50 / p90: blur only 7.20 / 8.69 ms; colour matrix outside the blur 7.74 / 9.43 ms; blur outside the colour matrix 6.01 / 7.57 ms. The gap is +1.73 ms at p50 (+29 %) [page] — [#196728](https://github.com/flutter/flutter/issues/196728)
- Cause: the colour-matrix filter asks its input for a snapshot with no coverage limit, so the inner blur processes the whole backdrop. gaaclarke (Member, 23 Nov 2026) says it "does sound problematic". No PR linked [page] — [#196728](https://github.com/flutter/flutter/issues/196728)

**#199216 (not a PR; an OpenGL ES memory issue)**
- #199216 is an issue, "[Impeller][GLES][Android] Render targets stay allocated in the background and after low memory warnings", opened 22 Dec 2026, status Backlog [page] — [#199216](https://github.com/flutter/flutter/issues/199216)
- On a moto g54 5G (PowerVR BXM-8-256, Android 15, Impeller OpenGL ES), `GL mtrack` memory before pressing HOME / 30 s after: master 305 / 305 MB; 3.50.3 322 / 321 MB; 3.50.3 with no blur on screen 19 / 19 MB [page] — [#199216](https://github.com/flutter/flutter/issues/199216)

**Related open faults in the same path**
- #199153: `ImageFilter.compose` runs the shader on the unscaled backdrop at some device pixel ratios, including 2.75 (the reporter ties 2.75 to 440 dpi Android phones); a 100 px square renders 50 px wide. Open, reproduced on 3.50.2 and 3.50.3 in host tests; the author points to PR #199157 as the fix, merge status not shown [page] — [#199153](https://github.com/flutter/flutter/issues/199153)
- #199275: a shader over a blur is shifted by the blur's padding when an Opacity or another filter sits in between; #199180 claims to fix it [page for the PR; issue title from snippet] — [PR #199180](https://github.com/flutter/flutter/pull/199180); [#199275](https://github.com/flutter/flutter/issues/199275)

### Inferences
- The motion note's snippet was accurate on the figures and range, but two things it could not show matter more: the figure has no device behind it, and the reporter's own reduced test differs by only 1–2 ms. Treat "over 20 ms" as one app's result, not as the cost of the recipe.
- The fix cannot be in any 3.47.x patch today, and nothing on the pages suggests it will be: the PRs are community drafts on master without cherry-pick requests. The earliest realistic vehicle is a release after 3.50; no version can be named.
- Because cost grows with the distance from the pass origin to the clip's bottom-right corner, a bottom bar is the worst case (texture close to full screen) and a top bar the best case. On a 1080 × 2400 screen a bottom bar's re-rasterized texture is roughly the whole screen instead of a strip. This follows from the source expression above; it has not been measured.
- Blurring inside the shader (a few taps on the raw backdrop, no `ImageFilter.compose`) is not mentioned on any page read. It would avoid the inner blur and probably the re-rasterization branch, but this is untested reasoning, and a wide blur from a few full-resolution taps looks poor. Do not treat it as a documented workaround.
- With the 2.75 pixel-ratio fault (#199153) open on 3.50.x, the compose path can also render wrongly on common 1080p Android phones, independent of speed.

### Gaps
- No frame-time measurement of this regression on any named Android phone exists on the pages read.
- Whether #199157, #199171, #199180 or #199181 will be merged, and into which release, is unknown.
- Whether 3.47 will receive patches after 3.47.9 was not established.
- PR #181743 itself and the 3.41.3 cherry-pick were not read; the attribution is the reporter's.

### Recommendation with parameters
- Do not ship `compose(outer: shader, inner: blur)` as the default on 3.47.x or 3.50.x. Build the glass as two tiers behind one widget:
  - Tier A (default): `BackdropFilter` with `ImageFilter.blur` only (the glass note's sigma), plus the rim light, top highlight and edge gradient drawn by a `CustomPainter` above it. This path is not touched by #194832.
  - Tier B (opt-in after measuring): the refraction shader, enabled per device only when the measured raster time allows (see section 4 for the test).
- Keep the pure-black shortcut (`enabled: false`), which section 2 confirms.
- Re-test tier B whenever a release contains #199180/#199181; the Mac figures suggest roughly a halving of GPU time (54–55 % for one button or a bottom bar with both PRs), which is not a phone result.

## 2. In 3.47 source: does `BackdropFilter.enabled: false` skip the capture on Impeller, and do `BackdropGroup` / `BackdropFilter.grouped` share one capture?

### Takeaway
Yes to both, with one limit. `enabled: false` never creates a `BackdropFilterLayer`, so the engine sees no backdrop filter at all. A `BackdropGroup` shares one captured backdrop texture across its filters, but the *filtered result* is shared only when every filter in the group is equal; two bars with different shader uniforms each run their own filter pass.

### Cited Findings
- `RenderBackdropFilter.paint` at 3.47.9 begins with `if (!_enabled) { super.paint(context, offset); return; }`; the `BackdropFilterLayer` is created and pushed only after that check [source@3.47.9] — [proxy_box.dart](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter/lib/src/rendering/proxy_box.dart)
- The same early return is present at tag 3.50.4 [source, 3.50.4] — [proxy_box.dart at 3.50.4](https://github.com/flutter/flutter/blob/3.50.4/packages/flutter/lib/src/rendering/proxy_box.dart)
- The widget documentation for `enabled` says: "Prefer setting enabled to `false` instead of creating a "no-op" filter type for performance reasons." [source@3.47.9] — [basic.dart](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter/lib/src/widgets/basic.dart)
- `RenderBackdropFilter.alwaysNeedsCompositing` is `child != null` regardless of `enabled` [source@3.47.9] — [proxy_box.dart](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter/lib/src/rendering/proxy_box.dart)
- `BackdropGroup`, `BackdropFilter.grouped` and `BackdropKey` exist at 3.47.9 [source@3.47.9] — [basic.dart](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter/lib/src/widgets/basic.dart); [layer.dart](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter/lib/src/rendering/layer.dart)
- In Impeller's `Canvas::SaveLayer`, when a backdrop id is used more than once in the scene the backdrop texture is captured once (`FlipBackdrop`) and stored in `backdrop_data->texture_slot`; later filters with the same id reuse it [source@3.47.9] — [canvas.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/display_list/canvas.cc)
- The filtered picture is shared only "If all filters on the shared backdrop layer are equal"; in that case it is rendered once by `RenderToSnapshot(renderer_, {}, {})`, with the comment `TODO(157110): compute minimum input hint` [source@3.47.9] — [canvas.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/display_list/canvas.cc)
- Equality is tracked per group as `data.all_filters_equal = (*data.last_backdrop == *shared_backdrop)` [source@3.47.9] — [dl_dispatcher.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/display_list/dl_dispatcher.cc)
- The capture can reuse the onscreen texture only if the device "supports framebuffer fetch", no backdrop filters remain, and the current pass is the onscreen pass [source@3.47.9] — [canvas.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/display_list/canvas.cc)
- Framebuffer fetch on OpenGL ES depends on the `GL_EXT_shader_framebuffer_fetch` extension; on Vulkan it is off when the `input_attachment_self_dependency_broken` workaround applies, which is set for Adreno ≤ 630 and all PowerVR [source@3.47.9] — [capabilities_gles.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/renderer/backend/gles/capabilities_gles.cc); [workarounds_vk.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/renderer/backend/vulkan/workarounds_vk.cc)
- A reviewer of #199180 notes that a `BackdropGroup` with one shared filter "still blurs the whole screen" [page] — [PR #199180](https://github.com/flutter/flutter/pull/199180)
- #196728's test deliberately gives each panel a slightly different sigma "so the group uses the per-filter path" [page] — [#196728](https://github.com/flutter/flutter/issues/196728)

### Inferences
- The pure-black shortcut is sound: with `enabled: false` there is no backdrop layer, so no readback, no offscreen target and no filter pass. The widget still forces compositing for its child, which is a small fixed cost, not a capture.
- Top bar plus bottom bar in one `BackdropGroup`: one capture, as the glass note assumed. If both use the *same* plain blur (same sigma, same tile mode), the blur also runs once, but over the whole screen (the `{}` coverage and TODO 157110). If they use the shader with per-bar uniforms (size, position, corner radius), the filters are not equal, so each bar runs its own blur and shader, and each hits #194832.
- For tier A (blur only) there is therefore a real choice: grouped with identical filters gives one full-screen blur shared by both bars; ungrouped gives two captures but each blur limited to its bar. Which is cheaper on a given phone is not known from source; it needs the measurement in section 4.

### Gaps
- Whether two `ImageFilter.shader` filters with identical uniforms compare equal in the display list (which would allow sharing) was not checked.
- No measurement compares grouped and ungrouped bars.

### Recommendation with parameters
- Black screens (no content behind the bar): `BackdropFilter(enabled: false, ...)` and paint the bar as a solid colour with the highlight line. Switch `enabled` from scroll offset (for example, enable once content has scrolled under the bar by more than 0 px), not per frame.
- Tier A bars: one `BackdropGroup` at the scaffold, `BackdropFilter.grouped` on each bar, and the *same* `ImageFilter.blur` object parameters on both so `all_filters_equal` holds.
- Sheets: a sheet covers a large area and moves; give it its own ungrouped `BackdropFilter` so its filter does not break equality for the bars.

## 3. Impeller on Android in 3.47: opt-out, below API 29, and the rules that force OpenGL ES

### Takeaway
In 3.47.9 the opt-out still works but is deprecated with a warning; below API 29 the engine uses Skia on OpenGL ES, where `ImageFilter.shader` is unavailable. Far more phones run Impeller on OpenGL ES than the earlier notes assumed, because every Adreno up to and including the 650 is sent to OpenGL ES, which covers most Snapdragon 4-, 6- and 7-series mid-range phones. The MediaTek threshold is vendor API below 32, not 31.

### Cited Findings

**Selection order in 3.47.9**
- Impeller is chosen only if `settings.enable_impeller` is true, `api_level >= kMinimumAndroidApiLevelForImpeller` (the constant is 29) and the EGL hardware is not Vivante; otherwise the result is `kSkiaOpenGLES` [source@3.47.9] — [flutter_main.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/platform/android/flutter_main.cc)
- `flutter_main.cc` has no differences between 3.47.9 and 3.50.4 — [3.50.4](https://github.com/flutter/flutter/blob/3.50.4/engine/src/flutter/shell/platform/android/flutter_main.cc)
- The opt-out is still honoured. Starting with it prints "[Action Required]: Impeller opt-out deprecated… `--no-enable-impeller` flag or the `io.flutter.embedding.android.EnableImpeller` `AndroidManifest.xml` entry. These options are going to go away in an upcoming Flutter release." The same text is still in 3.50.4 [source@3.47.9] — [shell.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/common/shell.cc)
- `ImageFilter.isShaderFilterSupported` "will only return true when the Impeller rendering engine is enabled"; creating an `ImageFilter.shader` when it is false throws `UnsupportedError` [source@3.47.9] — [painting.dart](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/lib/ui/painting.dart)
- Forcing a backend with `ImpellerBackend` (`opengles` or `vulkan`) is honoured only in debug and profile builds: the check sits inside `#ifndef FLUTTER_RELEASE` with the comment "Debug/Profile only functionality for testing a specific backend configuration" [source@3.47.9] — [flutter_main.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/platform/android/flutter_main.cc)
- The Java flag table nevertheless describes `ImpellerBackend` as "Allowed in release… Only settable via the manifest" [source@3.47.9] — [FlutterEngineFlags.java](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/platform/android/io/flutter/embedding/engine/FlutterEngineFlags.java)
- The Flutter tool's minimum Android SDK constant is 24 [source@3.47.9] — [gradle_utils.dart](https://github.com/flutter/flutter/blob/3.47.9/packages/flutter_tools/lib/src/android/gradle_utils.dart)

**Rules that return "no Vulkan" before a Vulkan context is tried** — all [source@3.47.9], [android_context_dynamic_impeller.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/platform/android/android_context_dynamic_impeller.cc)
- Emulators (`ro.hardware` goldfish/ranchu/qemu, model containing "gphone", or `/dev/qemu_pipe`).
- Huawei: `ro.com.google.clientidbase` equal to `android-huawei`.
- MediaTek: `ro.vendor.mediatek.platform` exists and the vendor API level is below 32 (`kMinimumAndroidApiLevelForMediaTekVulkan = 32`; the level is read from `ro.vendor.build.version.sdk`, falling back to the device API level).
- Board skip-list on `ro.product.board`: `exynos7870`, `exynos7880`, `exynos7872`, `exynos7884`, `exynos7885`, `exynos7904`, `exynos8890`, `exynos8895`, `exynos9609`, `exynos9610`, `exynos9611`, `exynos9810`, `exynos9820`, `exynos9825`, and `rk30sdk`.
- If none applies, a Vulkan context is created; if it is not valid, OpenGL ES is used.

**Rules applied after the Vulkan context exists (`IsKnownBadDriver`)** — all [source@3.47.9], [driver_info_vk.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/renderer/backend/vulkan/driver_info_vk.cc); the call site that falls back is [android_context_vk_impeller.cc](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/platform/android/android_context_vk_impeller.cc)
- Adreno: `if (adreno_gpu_ && *adreno_gpu_ <= AdrenoGPU::kAdreno650) return true;` with the comment "Fall back to OpenGL ES on older Adreno devices that require additional workarounds in the Impeller Vulkan back end such as disabling framebuffer fetch."
- The enum order puts these at or below the 650: 504–540, 605, 608, 610, 612, 613, 615, 616, 618, 619L, 619, 620, 630, 640, 642L, 642, 643L, 644, 650. Above it: 660, 663, 675, 680, 685, 690, 695, the 700 series and X series — [driver_info_vk.h](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/renderer/backend/vulkan/driver_info_vk.h)
- Huawei (Maleoon) GPUs: always.
- Samsung Xclipse: when the Vulkan API version is below 1.3.
- PowerVR: any GPU older than the CXT generation (so BXE/BXM/BXS/BXT and Rogue fall back); Pixel 10 only below driver 25.1.
- No Mali rule exists in this function.
- `driver_info_vk.cc` has no differences between 3.47.9 and 3.50.4 — [3.50.4](https://github.com/flutter/flutter/blob/3.50.4/engine/src/flutter/impeller/renderer/backend/vulkan/driver_info_vk.cc)

**How the OpenGL ES backend performs**
- #192147, Flutter 3.47.2, vivo V2424 (Adreno 610, Android 16, 120 Hz), release build, p50 frame / p50 raster / share of frames over 16.7 ms. Impeller OpenGL ES: plain 12.0 ms / 8.5 ms / 10 %; blur 46.8 ms / 28.8 ms / 99 %; all 71.7 ms / 41.7 ms / 100 %. Skia GL on the same phone: plain 6.7 / 3.4 / 0 %; blur 12.9 / 8.7 / 34 %; all 15.8 / 10.3 / 24 % [page] — [#192147](https://github.com/flutter/flutter/issues/192147)
- Cause given there: the OpenGL ES render pass re-issues about 25–35 GL calls per draw with no state cache. The issue is closed; linked PR #193427 is shown as closed, merge state not shown [page] — [#192147](https://github.com/flutter/flutter/issues/192147)
- `render_pass_gles.cc` at 3.47.9 contains no state cache; the 3.50.4 version of the file adds `RenderPassStateCache`, `BlendStateCache`, `StencilStateCache` and `DepthStateCache` (341 lines added, 175 removed between the tags) — [3.47.9](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/impeller/renderer/backend/gles/render_pass_gles.cc); [3.50.4](https://github.com/flutter/flutter/blob/3.50.4/engine/src/flutter/impeller/renderer/backend/gles/render_pass_gles.cc)
- The same issue reports that profile builds overstate OpenGL ES cost (plain scene 20.5 ms in profile against 12.0 ms in release) [page] — [#192147](https://github.com/flutter/flutter/issues/192147)

### Inferences
- "Android means Vulkan" is wrong for this app's audience. Which popular models fall where, by rule — the SoC and GPU of each model is **[memory]** and must be checked (for example on GSMArena) before it is relied on:
  - **OpenGL ES by the Adreno ≤ 650 rule**: Snapdragon 680/685 (Adreno 610): Redmi Note 11, Redmi Note 12 4G, Redmi Note 13 4G, Galaxy A23 4G, Galaxy A05s. Snapdragon 695 and 4 Gen 1 (Adreno 619): Redmi Note 11 Pro 5G, Redmi Note 12 5G, Poco X5 5G, Galaxy A23 5G. Snapdragon 4 Gen 2 (Adreno 613): Redmi 12 5G. Snapdragon 720G/732G (Adreno 618): Redmi Note 9 Pro, Redmi Note 10 Pro, Galaxy A52 4G, Galaxy A72. Snapdragon 778G (Adreno 642L): Galaxy A52s, Galaxy A73, Galaxy M52. Snapdragon 860/865/870 (Adreno 640/650): Poco X3 Pro, Poco F3, Galaxy S20 FE 5G.
  - **OpenGL ES by the Exynos board list**: Exynos 9611/9610: Galaxy A50, A50s, A51, M21, M30s, M31. Exynos 7904/7885/7870: Galaxy A30, A40, M20, older J and A models. Exynos 9820/9825: Galaxy S10 and Note10 (international).
  - **OpenGL ES by the MediaTek rule** (vendor API below 32): MediaTek phones whose vendor image is Android 12 or older, typically Helio G80/G85/G88/G95 models launched on Android 10–11 (Redmi 9, Redmi Note 9, Redmi 10, Redmi Note 10S; Galaxy A12, A22, A32 4G). Whether a system update raised `ro.vendor.build.version.sdk` on a given phone is not knowable without the phone.
  - **Vulkan (no rule applies)**: Mali phones on recent vendor images, for example Dimensity 6080/7025/7200 (Redmi Note 13 5G, Redmi Note 13 Pro+), Helio G99 (Redmi Note 13 Pro 4G, Poco M5, Galaxy A15 4G), Dimensity 1080 (Galaxy A34), Exynos 1280/1380/1480 (Galaxy A33, A53, A54, A55); and Adreno 660 or newer and all 700-series, for example Snapdragon 7s Gen 2 (Redmi Note 13 Pro 5G) and Snapdragon 6 Gen 1.
  - **Skia, no shader filter at all**: anything on Android 9 or older.
- On 3.47.x specifically, the OpenGL ES group pays the unfixed per-draw cost measured in #192147 (blur scene 46.8 ms p50 on an Adreno 610). The state cache visible in 3.50.4 is probably that fix, which would be a concrete reason to build on 3.50.x instead of 3.47.x; that the cache came from #193427 and how much it recovers were not confirmed.
- The opt-out is not a plan: it is deprecated, it removes `ImageFilter.shader`, and it would put every user on Skia.
- Release builds cannot be forced onto a backend by the manifest according to the C++ check, despite the Java comment. To test OpenGL ES on a Vulkan phone, use a profile build with `ImpellerBackend` set to `opengles`, and remember profile overstates OpenGL ES cost.

### Gaps
- The official Impeller page (docs.flutter.dev) was not reachable; whether it announces a removal version for the opt-out is unknown.
- Which PR introduced the Adreno ≤ 650 rule and in which release was not established (#178285 mentions an earlier deny-list commit `8834b42dff6e` and a wish to add the Adreno 650) — [#178285](https://github.com/flutter/flutter/issues/178285) [page].
- No public market-share figure was collected for how many of the app's users fall in the OpenGL ES group.
- There is no public Dart API, known to this research, that reports the active Impeller backend at run time; the engine only logs "Using the Impeller rendering backend (Vulkan)" or "(OpenGLES)".

### Recommendation with parameters
- Set `minSdk` deliberately: API 29 if the app should never run on Skia; otherwise guard every shader with `ImageFilter.isShaderFilterSupported` and fall back to tier A.
- Treat OpenGL ES as a first-class target: at least one test phone must be an Adreno 610/618/619 or Exynos 9611 device. Confirm the backend from logcat ("Using the Impeller rendering backend (…)").
- Prefer building on 3.50.x over 3.47.x for the OpenGL ES group, after checking the #192147 numbers on a real Adreno 610 phone.

## 4. Published measurements of `ImageFilter.shader` backdrop glass on mid-range Mali/Adreno or on OpenGL ES, and open OpenGL ES misrendering issues

### Takeaway
There is still no controlled, public frame-time measurement of an app-owned `ImageFilter.shader` glass on a mid-range phone on either backend. The few community results that exist are all bad news for mid-range hardware: a Redmi Note 13 5G drops to 32–80 fps in glass scenes on Vulkan, and a Mali-G57 tablet goes from 10.5 ms to 61–71 ms raster with glass on.

### Cited Findings
- liquidum PR #58 (merged 24 Dec 2026): Flutter 3.50.3, profile build, Impeller Vulkan, AWS Device Farm, `FrameTiming` for 10 s after 2 s warm-up, comparing Liquidum with `liquid_glass_widgets` 1.30.0. Pixel 6 (90 Hz): both hold 90 fps in every scene. Galaxy S24 Ultra (120 Hz): 12 glass shapes 98 fps for Liquidum, 120 fps for `liquid_glass_widgets` at `standard`. Redmi Note 13 5G (120 Hz): lens drag 80 fps against 55 fps; glass page scroll 32 fps against 43 fps; controls 120 fps for both; sheets "neither package is smooth" [page] — [liquidum PR #58](https://github.com/mohamedalsamrai/liquidum/pull/58)
- The same PR does not state SoC, GPU, frame times in ms or GPU time; the full tables are in a README not shown on the page [page] — [liquidum PR #58](https://github.com/mohamedalsamrai/liquidum/pull/58)
- liquidglass issue #250 (open, 22 Dec 2026): G-Tab C30 tablet, Unisoc T606, Mali-G57, Android 14, 1920 × 1200, Flutter example in profile on Impeller Vulkan: raster 61–71 ms (14–17 fps) with glass on, 10.5 ms (58.5 fps) with glass off. The page does not say how the glass is implemented [page] — [liquidglass #250](https://github.com/shayann07/liquidglass/issues/250)
- That project's response was adaptive quality: render scale drops to 0.25 while more than a quarter of frames are late; not yet verified on the tablet [page] — [liquidglass #250](https://github.com/shayann07/liquidglass/issues/250)
- `liquid_glass_widgets` issue #514: a morphing modal sheet on Android Vulkan allocates about 6 offscreen textures of 2–27 MB per frame with the raster thread near 90 % [snippet] — [liquid_glass_widgets #514](https://github.com/sdegenaar/liquid_glass_widgets/issues/514)
- `liquid_glass_widgets` issue #662: a modal sheet with a solid surface style still pays the glass clip/saveLayer cost and drops Android list scrolling to about 23 fps [snippet, title only] — [liquid_glass_widgets #662](https://github.com/sdegenaar/liquid_glass_widgets/issues/662)
- Plain blur on OpenGL ES, Adreno 610, Flutter 3.47.2: 46.8 ms p50 frame (see section 3) [page] — [#192147](https://github.com/flutter/flutter/issues/192147)
- Blur on OpenGL ES holds about 300 MB of GL memory against 19 MB without blur on a moto g54 (see section 1) [page] — [#199216](https://github.com/flutter/flutter/issues/199216)
- Y direction on OpenGL ES: the 3.47.9 API documentation for `ImageFilter.shader` says "When Impeller uses the OpenGL(ES) backend, the y-axis direction is reversed. Custom fragment shaders must invert the y-axis on GLES or they will render upside-down", with the example `#ifdef IMPELLER_TARGET_OPENGLES` / `uv.y = 1.0 - uv.y` [source@3.47.9] — [painting.dart](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/lib/ui/painting.dart)
- A community PR reports the opposite for a *backdrop* input on the Android emulator's OpenGL ES ("needs no y flip there") [snippet] — [liquidglass PR #53](https://github.com/shayann07/liquidglass/pull/53)
- #163302 reports content drawn upside down through `ImageFiltered` on an OpenGL ES device [snippet] — [#163302](https://github.com/flutter/flutter/issues/163302)
- #170820, "`ImageFilter.blur` breaks `ImageFilter.shader` in a `BackdropFilter` together" [snippet, title only] — [#170820](https://github.com/flutter/flutter/issues/170820)

### Inferences
- The only mid-range Vulkan data point with a named phone (Redmi Note 13 5G) says sheets are not smooth in either of two mature glass packages on Flutter 3.50.3. The spec's top-priority item (glass bars and sheets) should assume the same until measured otherwise.
- On the OpenGL ES group, plain blur alone already missed 60 Hz on 3.47.2; adding a refraction shader there is not credible without a measurement after the 3.50 state cache.
- The y-flip rule is documented but contradicted by one emulator report for backdrop inputs. The shader must be checked by eye on a real OpenGL ES phone with an asymmetric test image; do not trust either statement alone.

### Gaps
- No published measurement was found for `liquid_glass_renderer` by name, nor for any glass on Adreno 610/618/619 on OpenGL ES.
- No issue about Mali shader-precision faults specific to `ImageFilter.shader` was found; absence in two searches is not proof there is none.
- #514, #662, #163302, #170820 and liquidglass PR #53 were not opened.

### Recommendation with parameters
The measurement the notes lack has to be made in-house. A concrete protocol, modelled on the two that produced usable numbers above:
- Phones: one OpenGL ES Adreno (610 or 619), one Mali on Vulkan (Dimensity 6080 or Helio G99 class), one Exynos 9611 if reachable, one flagship as control.
- Build: release for the verdict (profile overstates OpenGL ES); profile only to read GPU time.
- Capture: `SchedulerBinding.instance.addTimingsCallback`, 2 s warm-up then 10 s per scene, report p50 and p90 of `rasterDuration` and the share of frames over budget. Budgets: 16.67 ms at 60 Hz, 11.11 ms at 90 Hz, 8.33 ms at 120 Hz.
- Scenes: (1) list scrolling under top and bottom bars, tier A grouped; (2) same, ungrouped; (3) same with tier B shader; (4) sheet dragged over content, tier A; (5) sheet, tier B; (6) black screen with `enabled: false` as the floor.
- Decision rule (proposed, not from a source): enable tier B on a device only if scene 3 keeps p90 raster within the active budget; otherwise stay on tier A; if tier A also fails in scene 1, use the solid bar. Apply the same rule at run time: sample the first 120 frames with glass visible and step down one tier if more than 25 % are over budget (the 25 % trigger mirrors liquidglass #250; the 120-frame window is a proposal).

## 5. Getting 90/120 Hz on HyperOS and One UI from a Flutter 3.47 app, and when the system still caps at 60 Hz

### Takeaway
There is no confirmed fix. Flutter's Android embedding at 3.47.9 never requests a refresh rate, the issue is still open with no engine change, and the last word in #160952 is that HyperOS decides per package name at install time, so `android:appCategory` helps only if it is present from the very first install. Nothing in #160952 concerns Samsung; the One UI claim rests on one unevidenced line in the duplicate issue.

### Cited Findings
- #160952 "Frame rate is locked to 60FPS on some android devices": Open, P2, `e: device-specific`, `team-android`. Devices named: Poco F5, Poco F5 Pro, Redmi, Infinix, Nothing Phone 2a, Nothing CMF 2, Redmi K80 (HyperOS 3, Android 16). No fix PR and no Flutter version containing a fix [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- jonahwilliams (18 Feb 2025): Flutter uses the standard Android frame APIs and cannot exceed what the platform delivers; OEM deny-lists and heuristics (for example about SurfaceView) can cap the rate [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- Source agrees that the embedding only *reads* the rate: the only refresh-rate calls in the Android shell at 3.47.9 are `Display.getRefreshRate()` in `VsyncWaiter.java`; there is no `setFrameRate`, `preferredRefreshRate` or `preferredDisplayModeId` anywhere in `shell/platform/android` or `impeller/toolkit/android` [source@3.47.9] — [VsyncWaiter.java](https://github.com/flutter/flutter/blob/3.47.9/engine/src/flutter/shell/platform/android/io/flutter/view/VsyncWaiter.java)
- `flutter_displaymode` results in the thread are mixed: on a Nothing Phone 2a a starter app ran at 60 fps and reached 120 fps after adding the plugin's `setHighRefreshRate()` (Flutter 3.29.0, Impeller Vulkan, profile; 25 Feb 2025); the original Poco F5 reporter says the plugin fails for them (Flutter 3.24.3) [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- On a Nothing CMF 2, `flutter_refresh_rate_control`'s `requestHighRefreshRate()` is reported to work (11 Sep 2026) [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- denizsafak (11 Sep 2026), from decompiling Xiaomi services: Flutter's template never sets `android:appCategory`, HyperOS may classify the app as a game and cap it at 60 Hz, and this is why the plugins fail; proposes `android:appCategory="productivity"` [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- playeriv65 (22 Oct 2026), Redmi K80 on HyperOS 3: `appCategory` does not help once a package is listed; classification is per package name at install time and persists until a cloud configuration reset or a new package name; checked with `dumpsys`. It "may still matter at classification time" [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- Earlier Xiaomi observations in the thread: clearing the data of Xiaomi's power/performance app gives 120 Hz briefly, then 60 Hz returns; one reporter believes only devices that received a debug install are affected and that a restart or settings reset is needed [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- #192600 (closed as a duplicate of #160952; locked 25 Sep 2026) names Xiaomi/HyperOS, Poco, Samsung and OnePlus and blames Xiaomi Game Turbo (`com.xiaomi.joyose`, `com.miui.powerkeeper`) and Samsung Game Booster. Its listed workarounds: `android:appCategory` on `<application>`; request the highest rate in `MainActivity.kt` through `preferredDisplayModeId` and `preferredRefreshRate`, re-asserted on resume; turn the app off in Game Booster. It states no Flutter version and gives no measurements [page] — [#192600](https://github.com/flutter/flutter/issues/192600)
- "Samsung" and "battery saver" do not appear in #160952; `Surface.setFrameRate` is not mentioned there either [page] — [#160952](https://github.com/flutter/flutter/issues/160952)
- Android's guidance: the frame-rate API is for apps targeting API 30 or higher, and "there is no guarantee that your app will get the frame rate you request with `setFrameRate()`" [page] — [Android frame rate guide](https://developer.android.com/media/optimize/performance/frame-rate)
- Android names the cases where the request is not honoured: "a higher priority surface may have a different frame rate setting, or the device may be in battery saver mode (setting a restriction on the display refresh rate to preserve battery)" [page] — [Android frame rate guide](https://developer.android.com/media/optimize/performance/frame-rate)
- Android's ranking of the three mechanisms: "In general, use `setFrameRate()` instead of `preferredDisplayModeId`"; `preferredRefreshRate` applies to all surfaces in the window and "is ignored for Surfaces that use `setFrameRate()`"; "If apps only want to change preferred refresh rate, it is preferred to use `preferredRefreshRate`, rather than `preferredDisplayModeId`"; for non-video use pass `FRAME_RATE_COMPATIBILITY_DEFAULT`; do not call `setFrameRate()` every frame [page] — [Android frame rate guide](https://developer.android.com/media/optimize/performance/frame-rate)
- Third-party reports on HyperOS say the window receives the preferred mode but Xiaomi's controller ignores `preferredDisplayModeId`, and suggest a rate-only `preferredRefreshRate` request or `Surface.setFrameRate`, re-applied on resume [snippet] — [iDroid PR #645](https://github.com/tiann/iDroid/pull/645); [dsh-Go #125](https://github.com/ccch1mneyyy/dsh-Go/issues/125)

### Inferences
- Order of actions, from cheapest and best-supported to least certain:
  1. Put `android:appCategory="productivity"` on `<application>` **before the first build is ever installed on a tester's phone or published**, because the one device-level investigation says the HyperOS decision is made per package at install and sticks.
  2. In `MainActivity` (Kotlin), in `onCreate` and again in `onResume`, set `window.attributes.preferredRefreshRate` to the highest rate reported by `display.supportedModes` at the current resolution, and also set `preferredDisplayModeId` to that mode's id. This is what `flutter_displaymode`'s `setHighRefreshRate()` does through a plugin, and it is the only approach with a positive result in #160952.
  3. Read back the active mode after two seconds and log it, so capped devices are visible in telemetry.
  4. Calling `Surface.setFrameRate` on Flutter's own surface is not exposed by the embedding; it would need custom native code against the FlutterView's surface and has no reported result for Flutter. Treat it as an experiment.
- The app cannot lift a cap in three situations: battery saver on (documented by Android); a package already classified by HyperOS (only a reset or a new application id clears it); and the user's own display setting at 60 Hz. One UI's behaviour is unknown.
- A dirty debug install can poison a test phone: the thread suggests a device that once had a debug build may stay at 60 Hz for that package. Verify 120 Hz on a phone that has only ever had the release build with the category set, after a restart, with the system "Show refresh rate" overlay on.
- For the spring tuning this means: 60 Hz is a normal state for a share of Xiaomi users and for every user in battery saver, not an edge case. Flutter's spring simulations are time-based, so stiffness and damping need no per-rate variants; what changes is the frame budget (16.67 ms against 8.33 ms) and how short a motion can be before it has too few frames: a 100 ms transition is 12 frames at 120 Hz and 6 at 60 Hz, a 50 ms one is 6 and 3. Keep any position-carrying motion at or above about 100 ms so it still has 6 frames at 60 Hz (a design proposal, not from a source).
- The heavier OpenGL ES group (section 3) and the 60 Hz group overlap on cheap Snapdragon Redmi phones, which softens the problem: those phones have a 16.67 ms budget rather than 8.33 ms.

### Gaps
- No confirmation, from Flutter or from Xiaomi, that `android:appCategory` set from first install prevents the HyperOS cap; it is one commenter's reading of decompiled services, partly contradicted by another commenter.
- No evidence at all for One UI: no Samsung device, version or measurement appears in either issue. Whether Samsung caps Flutter apps, and under which settings, is unconfirmed.
- The pub.dev pages of `flutter_displaymode` and `flutter_refresh_rate_control` were not read; their current versions, maintenance state and Android 15/16 behaviour are unverified.
- Whether HyperOS lowers the rate for idle (non-touch) content regardless of app requests was not researched.
- The Poco F5 result attributed to `flutter_displaymode` in the earlier motion note is contradicted on the page: the Poco F5 reporter says it fails.
