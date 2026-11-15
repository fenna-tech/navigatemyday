import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/result.dart';

/// What [GroupsRepository.syncAll] collected, to be applied in order.
///
/// Apply every page in [pages] (tombstones first, then upserts, per page),
/// then upsert [restoredGroups], then store [cursor]. If [failure] is set the
/// sync stopped early: the pages and [cursor] are still valid progress; show a
/// retry banner.
class SyncOutcome {
  const SyncOutcome({
    required this.cursor,
    this.pages = const [],
    this.restoredGroups = const [],
    this.cursorWasReset = false,
    this.failure,
  });

  /// The cursor to keep: the last one the server sent, the caller's own when
  /// the server sent none, or null after a reset (410) that did not complete.
  final String? cursor;

  /// Sync pages in the order received.
  final List<SyncResponse> pages;

  /// Groups returned by a `POST /groups/restore` that ran during this call
  /// (after a 401). Upsert them; their tokens are already stored.
  final List<SharedGroup> restoredGroups;

  /// The server answered 410 and the sync restarted from a null cursor. The
  /// pages are a full resync; rows deleted while the cursor was stale are not
  /// reported.
  final bool cursorWasReset;

  /// Why the sync stopped early (page cap, second 410, error on a later
  /// page), or null when it ran to the end.
  final AppFailure? failure;
}

/// Groups data source: the NMD backend (`docs/integrations/nmd-backend.md`).
///
/// Every method returns a [Result]; failures are [AppFailure]s and no
/// transport or storage exception escapes. The repository owns the device id
/// (`nmd.deviceID`) and the per-group tokens (`nmd.token.<groupId>`) in secure
/// storage. Group data itself is not kept here: callers hold it.
abstract interface class GroupsRepository {
  /// `POST /groups`. Stores the returned token. A missing token is
  /// [InvalidResponseFailure] and nothing is stored (G-R14).
  Future<Result<SharedGroup, AppFailure>> createGroup({required String name});

  /// `POST /groups/join` with `{code, asViewer}`. Stores the returned token.
  /// A missing token is [InvalidResponseFailure] (G-R14).
  Future<Result<SharedGroup, AppFailure>> joinGroup({
    required String code,
    bool asViewer = false,
  });

  /// `POST /groups/restore`: re-fetches this device's tokens, stores them and
  /// returns their groups. Never removes tokens that are not in the answer.
  Future<Result<List<SharedGroup>, AppFailure>> restore();

  /// Cold start (G-R54): calls [restore] once when no token is stored, else
  /// does nothing and returns an empty list.
  Future<Result<List<SharedGroup>, AppFailure>> restoreIfEmpty();

  /// One `POST /sync` page with every stored token. No paging, no recovery
  /// beyond the 401 restore-once; prefer [syncAll].
  Future<Result<SyncResponse, AppFailure>> sync({String? cursor});

  /// Pages through `/sync` from [cursor] (null = full sync): at most 50
  /// pages, one cursor reset on 410 (then [GoneFailure]), one restore on 401,
  /// the previous cursor kept when a page has none, `hasMore` without a
  /// cursor is [InvalidResponseFailure]. Tokens of removed groups are
  /// deleted. Concurrent calls share one run (the later caller gets the first
  /// caller's result; the later caller's `cursor` is ignored). A 410 with a null
  /// cursor is not reset: it fails as [GoneFailure].
  ///
  /// `Err` only when nothing was gained; otherwise `Ok` with
  /// [SyncOutcome.failure] set if it stopped early. With no stored token it
  /// makes no request and returns an empty outcome with [cursor].
  Future<Result<SyncOutcome, AppFailure>> syncAll({String? cursor});

  /// `PATCH /groups/:id`: rename ([name]) and/or [rotateCode] (new join code).
  Future<Result<SharedGroup, AppFailure>> updateGroup(
    String groupId, {
    String? name,
    bool rotateCode = false,
  });

  /// `DELETE /groups/:id` (owner). Removes the stored token on success.
  Future<Result<void, AppFailure>> deleteGroup(String groupId);

  /// `DELETE /groups/:id/members/me`. Removes the stored token on success.
  Future<Result<void, AppFailure>> leaveGroup(String groupId);

  /// `GET /groups/:id/members`.
  Future<Result<List<GroupMember>, AppFailure>> listMembers(String groupId);

  /// `PATCH /groups/:id/members/me`.
  Future<Result<GroupMember, AppFailure>> updateMyMember(
    String groupId, {
    String? deviceName,
    String? provider,
    String? idToken,
  });

  /// `DELETE /groups/:id/members/:memberId` (owner).
  Future<Result<void, AppFailure>> revokeMember(
    String groupId,
    String memberId,
  );

  /// `POST /groups/:id/places`.
  Future<Result<GroupPlace, AppFailure>> createPlace(
    String groupId, {
    String? id,
    required String name,
    required String address,
  });

  /// `PATCH /groups/:id/places/:placeId`.
  Future<Result<GroupPlace, AppFailure>> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
  });

  /// `DELETE /groups/:id/places/:placeId`.
  Future<Result<void, AppFailure>> deletePlace(String groupId, String placeId);

  /// `POST /groups/:id/events`. Times are sent as UTC (`...Z`).
  Future<Result<GroupEvent, AppFailure>> createEvent(
    String groupId, {
    String? id,
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
  });

  /// `PATCH /groups/:id/events/:eventId`. Times are sent as UTC (`...Z`).
  Future<Result<GroupEvent, AppFailure>> updateEvent(
    String groupId,
    String eventId, {
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
  });

  /// `DELETE /groups/:id/events/:eventId`.
  Future<Result<void, AppFailure>> deleteEvent(String groupId, String eventId);

  /// `PUT /groups/:id/daysheet/:date` (`date` = `YYYY-MM-DD`).
  Future<Result<GroupDaySheet, AppFailure>> putDaySheet(
    String groupId,
    String date,
    List<String> eventIds,
  );

  /// `GET <origin>/api/health`: true only on 200; never throws.
  Future<bool> checkHealth();
}
