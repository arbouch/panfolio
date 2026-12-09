import 'package:flutter_riverpod/flutter_riverpod.dart';

final pendingSharedLinkProvider =
    NotifierProvider<PendingSharedLinkController, String?>(
      PendingSharedLinkController.new,
    );

class PendingSharedLinkController extends Notifier<String?> {
  @override
  String? build() => null;

  void store(String url) => state = url;

  String? take() {
    final url = state;
    state = null;
    return url;
  }
}
