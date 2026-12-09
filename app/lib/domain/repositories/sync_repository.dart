abstract class SyncRepository {
  Future<void> sync();
  Future<void> push();
  Future<void> pull();
  Stream<SyncStatus> get status;
}

enum SyncStatus { idle, syncing, error, success }
