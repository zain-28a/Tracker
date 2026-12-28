// Switches the process time zone, so date maths can be tested across
// daylight-saving changes with the real `DateTime`, not a model of it.

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef _SetenvC = Int32 Function(Pointer<Utf8>, Pointer<Utf8>, Int32);
typedef _SetenvDart = int Function(Pointer<Utf8>, Pointer<Utf8>, int);
typedef _TzsetC = Void Function();
typedef _TzsetDart = void Function();

/// Whether [setTimeZone] works on this machine (Linux and macOS).
bool get canSetTimeZone => Platform.isLinux || Platform.isMacOS;

/// Sets the process time zone to [tz], a POSIX TZ string such as
/// `EST5EDT,M3.2.0,M11.1.0` or `UTC0`. POSIX strings need no zone database.
void setTimeZone(String tz) {
  final libc = DynamicLibrary.process();
  final setenv = libc.lookupFunction<_SetenvC, _SetenvDart>('setenv');
  final tzset = libc.lookupFunction<_TzsetC, _TzsetDart>('tzset');
  final name = 'TZ'.toNativeUtf8();
  final value = tz.toNativeUtf8();
  try {
    setenv(name, value, 1);
    tzset();
  } finally {
    malloc.free(name);
    malloc.free(value);
  }
}
