import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/services/api_service.dart';

void main() {
  group('contentTypeFor — the web POD viewer previews only image/* files', () {
    test('scanner and camera JPEGs', () {
      expect(contentTypeFor('DOCUMENT_SCAN_1_20261219_101010.jpg'), 'image/jpeg');
      expect(contentTypeFor('IMG_1.JPEG'), 'image/jpeg');
    });

    test('other images', () {
      expect(contentTypeFor('shot.png'), 'image/png');
      expect(contentTypeFor('shot.webp'), 'image/webp');
    });

    test('anything else stays generic', () {
      expect(contentTypeFor('photo.heic'), 'application/octet-stream');
      expect(contentTypeFor('noext'), 'application/octet-stream');
    });
  });

  group('chunk — the upload API takes at most 10 files per request', () {
    test('splits into full batches plus the rest', () {
      final batches = chunk(List.generate(23, (i) => i), 10);
      expect(batches.map((b) => b.length).toList(), [10, 10, 3]);
      expect(batches.expand((b) => b).toList(), List.generate(23, (i) => i));
    });

    test('nothing to send, no batches', () {
      expect(chunk(<int>[], 10), isEmpty);
    });
  });

  group('serverMessage', () {
    test('reads the backend message', () {
      expect(serverMessage('{"message":"Trip is at \\"loading\\". Refresh and try again."}', 'f'),
          'Trip is at "loading". Refresh and try again.');
    });

    test('reads the upload API error field', () {
      expect(serverMessage('{"error":"File upload failed"}', 'f'), 'File upload failed');
    });

    test('falls back when the body is not JSON or has no message', () {
      expect(serverMessage('<html>502</html>', 'f'), 'f');
      expect(serverMessage('{"message":"  "}', 'f'), 'f');
      expect(serverMessage('[]', 'f'), 'f');
    });
  });
}
