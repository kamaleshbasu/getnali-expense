import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class Ledger {
  Ledger({required this.id, required this.ownerId, required this.ownerEmail, required this.name});
  final String id;
  final String ownerId;
  final String ownerEmail;
  final String name;

  factory Ledger.fromRow(Map<String, dynamic> r) => Ledger(
        id: r['id'] as String,
        ownerId: r['owner_id'] as String,
        ownerEmail: (r['owner_email'] ?? '') as String,
        name: (r['name'] ?? 'Receipts') as String,
      );
}

class Member {
  Member({
    required this.id,
    required this.email,
    required this.userId,
    required this.defaultAction,
    required this.status,
    required this.invitedAt,
  });
  final String id;
  final String email;
  final String? userId;

  /// accept | reject
  final String defaultAction;

  /// invited | active | revoked
  final String status;
  final DateTime invitedAt;

  factory Member.fromRow(Map<String, dynamic> r) => Member(
        id: r['id'] as String,
        email: r['email'] as String,
        userId: r['user_id'] as String?,
        defaultAction: r['default_action'] as String,
        status: r['status'] as String,
        invitedAt: DateTime.parse(r['invited_at'] as String),
      );
}

class Submission {
  Submission({
    required this.id,
    required this.ledgerId,
    required this.uploadedBy,
    required this.uploaderEmail,
    required this.storagePath,
    required this.mimeType,
    required this.status,
    required this.importedAt,
    required this.createdAt,
    this.decidedAt,
  });
  final String id;
  final String ledgerId;
  final String uploadedBy;
  final String uploaderEmail;
  final String storagePath;
  final String mimeType;

  /// pending (waiting for the owner) | accepted | rejected
  final String status;
  final DateTime? importedAt;
  final DateTime createdAt;
  final DateTime? decidedAt;

  bool get isPending => status == 'pending';

  factory Submission.fromRow(Map<String, dynamic> r) => Submission(
        id: r['id'] as String,
        ledgerId: r['ledger_id'] as String,
        uploadedBy: r['uploaded_by'] as String,
        uploaderEmail: (r['uploader_email'] ?? '') as String,
        storagePath: r['storage_path'] as String,
        mimeType: (r['mime_type'] ?? 'image/jpeg') as String,
        status: r['status'] as String,
        importedAt: r['imported_at'] == null ? null : DateTime.parse(r['imported_at'] as String),
        createdAt: DateTime.parse(r['created_at'] as String),
        decidedAt: r['decided_at'] == null ? null : DateTime.parse(r['decided_at'] as String),
      );
}

/// Invites and shared submissions. Everything else stays on the device.
class CollabService {
  CollabService(this._sb);
  final SupabaseClient _sb;
  static const bucket = 'submissions';

  String get _uid => _sb.auth.currentUser!.id;

  /// Links any pending invites for this email to the signed-in account.
  Future<void> claimInvites() => _sb.rpc('claim_invites');

  Future<Ledger> myLedger() async {
    final row = await _sb.from('ledgers').select().eq('owner_id', _uid).maybeSingle();
    if (row != null) return Ledger.fromRow(row);
    final created = await _sb
        .from('ledgers')
        .insert({'owner_id': _uid, 'owner_email': _sb.auth.currentUser!.email})
        .select()
        .single();
    return Ledger.fromRow(created);
  }

  /// Ledgers other people have invited me to.
  Future<List<Ledger>> sharedWithMe() async {
    final rows = await _sb
        .from('ledger_members')
        .select('ledgers(*)')
        .eq('user_id', _uid)
        .eq('status', 'active');
    return [
      for (final r in rows)
        if (r['ledgers'] != null) Ledger.fromRow(r['ledgers'] as Map<String, dynamic>),
    ];
  }

  Future<List<Member>> members(String ledgerId) async {
    final rows = await _sb
        .from('ledger_members')
        .select()
        .eq('ledger_id', ledgerId)
        .neq('status', 'revoked')
        .order('invited_at');
    return rows.map(Member.fromRow).toList();
  }

  /// Creates the invite and emails it (edge function `send-invite`).
  Future<void> invite(String email) async {
    final res = await _sb.functions.invoke('send-invite', body: {'email': email.trim()});
    if (res.status != 200) {
      throw Exception((res.data is Map ? res.data['error'] : null) ?? 'Invite failed.');
    }
  }

  Future<void> setDefaultAction(String memberId, String action) =>
      _sb.from('ledger_members').update({'default_action': action}).eq('id', memberId);

  Future<void> revoke(String memberId) =>
      _sb.from('ledger_members').update({'status': 'revoked'}).eq('id', memberId);

  /// Invitee side: upload a receipt to someone else's ledger. Returns the
  /// status the owner's rule gave it: 'pending' or 'accepted'.
  Future<String> submit(String ledgerId, Uint8List bytes, String mimeType) async {
    final ext = mimeType == 'application/pdf' ? 'pdf' : 'jpg';
    final path = '$ledgerId/${const Uuid().v4()}.$ext';
    await _sb.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType),
        );
    final row = await _sb
        .from('submissions')
        .insert({
          'ledger_id': ledgerId,
          'uploaded_by': _uid,
          'uploader_email': _sb.auth.currentUser!.email,
          'storage_path': path,
          'mime_type': mimeType,
        })
        .select('id, status')
        .single();
    // Waiting for approval: let the owner know (the function throttles itself).
    if (row['status'] == 'pending') {
      try {
        await _sb.functions.invoke('notify-owner', body: {'submission_id': row['id']});
      } catch (_) {}
    }
    return row['status'] as String;
  }

  Future<List<Submission>> mySubmissions() async {
    final rows = await _sb
        .from('submissions')
        .select()
        .eq('uploaded_by', _uid)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Submission.fromRow).toList();
  }

  /// Owner side: everything submitted to my ledger.
  Future<List<Submission>> submissionsFor(String ledgerId) async {
    final rows = await _sb
        .from('submissions')
        .select()
        .eq('ledger_id', ledgerId)
        .order('created_at', ascending: false)
        .limit(500);
    return rows.map(Submission.fromRow).toList();
  }

  Future<Uint8List> download(String storagePath) =>
      _sb.storage.from(bucket).download(storagePath);

  Future<void> setSubmissionStatus(String id, String status) => _sb
      .from('submissions')
      .update({'status': status, 'decided_at': DateTime.now().toUtc().toIso8601String()})
      .eq('id', id);

  Future<void> markImported(String id) => _sb
      .from('submissions')
      .update({'imported_at': DateTime.now().toUtc().toIso8601String()})
      .eq('id', id);

  Future<void> deleteAccount() async {
    final res = await _sb.functions.invoke('delete-account');
    if (res.status != 200) throw Exception('Could not delete the account.');
    await _sb.auth.signOut();
  }
}
