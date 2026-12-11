import 'package:flutter/services.dart';

abstract class SystemActionsGateway {
  Future<bool> exportJsonFile({
    required String suggestedFileName,
    required String jsonContent,
  });

  Future<String?> pickJsonFileContent();

  Future<bool> openExternalUrl(String url);
}

class FakeSystemActionsGateway implements SystemActionsGateway {
  final List<(String, String)> exportedFiles = [];
  final List<String> openedUrls = [];
  bool exportResult = true;
  bool openUrlResult = true;
  String? nextPickedJsonContent;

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
}
