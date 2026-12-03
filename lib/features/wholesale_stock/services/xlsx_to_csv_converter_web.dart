import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('raigonXlsxToCsv')
external JSString _raigonXlsxToCsv(JSString base64Data);

Future<String> convertXlsxBytesToCsv(Uint8List bytes) async {
  final base64Str = base64Encode(bytes);
  return _raigonXlsxToCsv(base64Str.toJS).toDart;
}
