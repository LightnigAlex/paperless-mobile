import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:paperless_mobile/api/paperless_api.dart';
import 'package:paperless_mobile/core/security/session_manager_impl.dart';
import 'package:paperless_mobile/features/logging/data/logger.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  _FakeHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  setUpAll(() {
    logger = Logger(level: Level.off);
  });

  group('PaperlessUserApi.getUiSettings', () {
    late SessionManagerImpl sessionManager;
    late PaperlessUserApi userApi;

    setUp(() {
      sessionManager = SessionManagerImpl()
        ..updateSettings(
          baseUrl: 'https://paperless.example.com',
          authToken: 'test-token',
        );
      userApi = PaperlessUserApiImpl(sessionManager.client);
    });

    tearDown(() => sessionManager.resetSettings());

    test(
      'reports the missing UISettings permission when the server answers 403',
      () async {
        // paperless-ngx answers like this for users without the
        // "UISettings → View" permission, e.g. freshly created non-admins.
        sessionManager.client.httpClientAdapter = _FakeHttpClientAdapter(
          (options) async => _jsonResponse({
            'detail': 'You do not have permission to perform this action.',
          }, HttpStatus.forbidden),
        );

        await expectLater(
          userApi.getUiSettings(),
          throwsA(
            isA<PaperlessApiException>()
                .having(
                  (exception) => exception.code,
                  'code',
                  ErrorCode.missingUiSettingsPermission,
                )
                .having(
                  (exception) => exception.httpStatusCode,
                  'httpStatusCode',
                  HttpStatus.forbidden,
                ),
          ),
        );
      },
    );

    test('parses the settings of a non-admin user', () async {
      String? requestedPath;
      sessionManager.client.httpClientAdapter = _FakeHttpClientAdapter((
        options,
      ) async {
        requestedPath = options.path;
        return _jsonResponse({
          'user': {
            'id': 4,
            'username': 'typicaluser',
            'is_staff': false,
            'is_superuser': false,
            'groups': <int>[],
          },
          'settings': {
            'update_checking': {'backend_setting': 'default'},
            'trash_delay': 30,
          },
          'permissions': ['view_document', 'view_uisettings'],
        }, HttpStatus.ok);
      });

      final uiSettings = await userApi.getUiSettings();

      expect(requestedPath, '/api/ui_settings/');
      expect(uiSettings.user.username, 'typicaluser');
      expect(uiSettings.user.isSuperuser, isFalse);
      expect(uiSettings.permissions, ['view_document', 'view_uisettings']);
    });

    test(
      'keeps reporting other failures as a UI settings load error',
      () async {
        sessionManager.client.httpClientAdapter = _FakeHttpClientAdapter(
          (options) async => _jsonResponse({
            'detail': 'Server error',
          }, HttpStatus.internalServerError),
        );

        await expectLater(
          userApi.getUiSettings(),
          throwsA(
            isNot(
              isA<PaperlessApiException>().having(
                (exception) => exception.code,
                'code',
                ErrorCode.missingUiSettingsPermission,
              ),
            ),
          ),
        );
      },
    );
  });
}
