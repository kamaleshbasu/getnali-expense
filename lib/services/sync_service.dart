import '../data/receipt_repository.dart';
import 'collab_service.dart';
import 'extraction_service.dart';

class SyncResult {
  int imported = 0;
  int failed = 0;
  String? lastError;
}

/// Pulls invitees' accepted submissions into the owner's local database,
/// running extraction with the owner's own API key.
class SyncService {
  SyncService({required this.collab, required this.repo, required this.extraction});
  final CollabService collab;
  final ReceiptRepository repo;
  final ExtractionService extraction;

  bool _running = false;

  Future<SyncResult> importPending() async {
    final result = SyncResult();
    if (_running) return result;
    _running = true;
    try {
      final ledger = await collab.myLedger();
      final subs = await collab.submissionsFor(ledger.id);
      for (final s in subs) {
        if (s.status != 'accepted' || s.importedAt != null) continue;
        final existing = await repo.bySubmission(s.id);
        if (existing != null) {
          await collab.markImported(s.id);
          continue;
        }
        try {
          result.imported += (await importOne(s)).length;
        } on MissingApiKeyException catch (e) {
          result.lastError = e.toString();
          break;
        } on MissingConsentException {
          result.lastError = 'Allow AI reading in Settings to process shared receipts.';
          break;
        } catch (e) {
          result.failed++;
          result.lastError = e.toString();
        }
      }
    } finally {
      _running = false;
    }
    return result;
  }

  /// Returns the new receipt ids (a shared file can hold several receipts).
  Future<List<String>> importOne(Submission s) async {
    final bytes = await collab.download(s.storagePath);
    final ids = await extraction.process(
      bytes,
      s.mimeType,
      origin: ReceiptOrigin(
        source: 'invitee',
        uploadedByUserId: s.uploadedBy,
        uploadedByEmail: s.uploaderEmail,
        submissionId: s.id,
      ),
    );
    await collab.markImported(s.id);
    return ids;
  }

  /// Owner overrides the default for one submission.
  Future<void> decide(Submission s, {required bool accept}) async {
    await collab.setSubmissionStatus(s.id, accept ? 'accepted' : 'rejected');
    final local = await repo.bySubmission(s.id);
    if (local != null) {
      await repo.setStatusForSubmission(s.id, accept ? 'accepted' : 'rejected');
    } else if (accept) {
      await importOne(s);
      await repo.setStatusForSubmission(s.id, 'accepted'); // stamps decidedAt
    }
  }
}
