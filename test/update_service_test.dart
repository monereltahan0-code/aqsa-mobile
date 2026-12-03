import 'package:el_aqsa_company_app/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UpdateService version comparison', () {
    test('normalizeVersion strips v prefix and build metadata', () {
      expect(UpdateService.normalizeVersion('v1.0.1'), '1.0.1');
      expect(UpdateService.normalizeVersion('V2.3.4+15'), '2.3.4');
      expect(UpdateService.normalizeVersion('1.2.0-beta'), '1.2.0');
    });

    test('isNewerVersion compares semantic versions accurately', () {
      expect(UpdateService.isNewerVersion('v1.0.1', '1.0.0'), isTrue);
      expect(UpdateService.isNewerVersion('v1.10.0', '1.2.0'), isTrue);
      expect(UpdateService.isNewerVersion('v2.0.0', '1.9.9'), isTrue);
      expect(UpdateService.isNewerVersion('v1.0.0', '1.0.0'), isFalse);
      expect(UpdateService.isNewerVersion('v1.0.0', '1.0.1'), isFalse);
    });
  });
}
