{{flutter_js}}
{{flutter_build_config}}

// Load the renderer from the app's own files instead of a CDN, so the app
// starts without reaching any other host.
_flutter.loader.load({
  config: { canvasKitBaseUrl: "canvaskit/" },
});
