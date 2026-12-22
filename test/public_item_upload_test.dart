import 'package:flutter_test/flutter_test.dart';
import 'package:waste2wealth/core/localization/ui_translations.dart';
import 'package:waste2wealth/services/public_item_upload.dart';

void main() {
  test('Edge Function codes map to friendly, translated messages', () {
    const cases = {
      'quota_exceeded': 'Photo upload limit reached. Try again tomorrow.',
      'recent_auth_required': 'Please sign in again, then retry the photo upload.',
      'invalid_auth': 'Please sign in again, then retry the photo upload.',
      'student_not_approved': 'Photo uploads need an approved student verification.',
      'unsupported_image': 'Use a JPEG, PNG or WebP photo.',
      'not_configured': 'Photo uploads are not available right now. Please try again later.',
    };
    cases.forEach((code, message) {
      expect(PublicItemUpload.messageFor(400, code), message);
      expect(UiTranslations.translate(message, languageCode: 'bn'), isNot(message));
    });
    expect(PublicItemUpload.messageFor(429, null), cases['quota_exceeded']);
    expect(PublicItemUpload.messageFor(500, 'anything'), 'Photo upload failed. Please try again.');
    expect(UiTranslations.translate('Photo upload failed. Please try again.', languageCode: 'bn'),
        isNot('Photo upload failed. Please try again.'));
  });

  test('a build without public Supabase configuration reports not configured', () {
    // Tests run without --dart-define, like a misconfigured build.
    expect(PublicItemUpload.configured, isFalse);
  });
}
