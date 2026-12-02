import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('window')
external JSObject get _window;

JSExportedDartFunction? _beforeUnloadHandler;

void setWebLeaveGuard(bool enabled) {
  if (enabled) {
    _beforeUnloadHandler ??= ((JSObject event) {
      event.setProperty('returnValue'.toJS, ''.toJS);
    }).toJS;
    _window.setProperty('onbeforeunload'.toJS, _beforeUnloadHandler);
  } else {
    _window.setProperty('onbeforeunload'.toJS, null);
  }
}
