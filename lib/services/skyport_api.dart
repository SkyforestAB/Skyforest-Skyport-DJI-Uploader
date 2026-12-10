import '../models.dart';
import 'photo_source.dart';

class SkyportSession {
  const SkyportSession({required this.email, required this.offlineUntil});
  final String email;

  /// Skyport's refresh token lasts 7 days: after that the pilot must log in again with a connection.
  final DateTime offlineUntil;
}

class SyncData {
  const SyncData({required this.customer, required this.missionName, required this.recipes, required this.polygons});
  final String customer;
  final String missionName;
  final List<String> recipes;
  final List<FlightPolygon> polygons;
}

class UploadProgress {
  const UploadProgress({required this.sentBytes, required this.bytesPerSecond, this.confirmed = false});
  final int sentBytes;
  final double bytesPerSecond;

  /// True on the last event: Skyport has every part and the checksum matches.
  final bool confirmed;
}

/// What the app needs from Skyport. The real client goes against Skyport 2's API only
/// (login, sync, create upload, send the archive in parts, complete) - see docs/SPEC.md.
abstract class SkyportApi {
  Future<SkyportSession> login(String email, String password);
  Future<SyncData> sync();

  /// Sends the job's archive from [job.sentBytes] on (Skyport tells which parts it already
  /// holds, so an interrupted upload continues where it stopped). Cancel the subscription to stop.
  Stream<UploadProgress> upload(UploadJob job);
}

class FakeSkyportApi implements SkyportApi {
  @override
  Future<SkyportSession> login(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (email.trim().isEmpty || password.isEmpty) {
      throw const FormatException('Fyll i e-post och lösenord.');
    }
    return SkyportSession(email: email.trim(), offlineUntil: DateTime.now().add(const Duration(days: 7)));
  }

  @override
  Future<SyncData> sync() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return const SyncData(
      customer: 'Skyforest_Skyport_Mission_DEMO',
      missionName: 'Bergsjö röjning 2026',
      recipes: ['Ortofoto + CTM (från kartans preset)', 'Ortofoto'],
      polygons: fakePolygons,
    );
  }

  @override
  Stream<UploadProgress> upload(UploadJob job) async* {
    const rate = 2.0e6; // shown to the pilot
    const step = Duration(milliseconds: 200);
    // Sped up so a flight finishes in about ten seconds on the PC.
    final perStep = (job.totalBytes / 50).ceil();
    var sent = job.sentBytes;
    while (sent < job.totalBytes) {
      await Future<void>.delayed(step);
      sent += perStep;
      if (sent > job.totalBytes) sent = job.totalBytes;
      yield UploadProgress(sentBytes: sent, bytesPerSecond: rate);
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    yield UploadProgress(sentBytes: job.totalBytes, bytesPerSecond: 0, confirmed: true);
  }
}
