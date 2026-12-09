abstract class SyncRepository {
  Future<void> sync();
  Future<void> push();
  Future<void> pull();
  Stream<SyncStatus> get status;
}

enum SyncStatus { idle, syncing, error, success }

class NoopSyncRepository implements SyncRepository {
  @override
  Future<void> pull() async {}

  @override
  Future<void> push() async {}

  @override
  Future<void> sync() async {}

  @override
  Stream<SyncStatus> get status => Stream.value(SyncStatus.idle);
}
