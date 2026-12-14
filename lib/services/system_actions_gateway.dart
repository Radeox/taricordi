import 'package:flutter/services.dart';

abstract class SystemActionsGateway {
  Future<bool> exportJsonFile({
    required String suggestedFileName,
    required String jsonContent,
  });

  Future<String?> pickJsonFileContent();

  Future<bool> openExternalUrl(String url);

  Future<String?> getAppVersion();
}

class FakeSystemActionsGateway implements SystemActionsGateway {
  final List<(String, String)> exportedFiles = [];
  final List<String> openedUrls = [];
  bool exportResult = true;
  bool openUrlResult = true;
  String? nextPickedJsonContent;
  String? appVersion = '1.1.2';

  @override
  Future<bool> exportJsonFile({
    required String suggestedFileName,
    required String jsonContent,
  }) async {
    if (exportResult) {
      exportedFiles.add((suggestedFileName, jsonContent));
    }
    return exportResult;
  }

  @override
  Future<String?> pickJsonFileContent() async {
    return nextPickedJsonContent;
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return openUrlResult;
  }

  @override
  Future<String?> getAppVersion() async {
    return appVersion;
  }
}

class AndroidSystemActionsGateway implements SystemActionsGateway {
  AndroidSystemActionsGateway({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'it.radeox.taricordi/system';
  final MethodChannel _channel;

  @override
  Future<bool> exportJsonFile({
    required String suggestedFileName,
    required String jsonContent,
  }) async {
    final result = await _channel.invokeMethod<bool>('exportJsonFile', {
      'fileName': suggestedFileName,
      'content': jsonContent,
    });
    return result == true;
  }

  @override
  Future<String?> pickJsonFileContent() async {
    return _channel.invokeMethod<String>('pickJsonFileContent');
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    final result = await _channel.invokeMethod<bool>('openExternalUrl', {
      'url': url,
    });
    return result == true;
  }

  @override
  Future<String?> getAppVersion() async {
    try {
      return await _channel.invokeMethod<String>('getAppVersion');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
