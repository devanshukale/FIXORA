import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fixora_cloud.dart';
import 'photo_storage.dart' as photo_storage;
import 'voice_note_storage.dart' as voice_note_storage;
import 'rate_card.dart';

const _navy = Color(0xFF102A43);
const _blue = Color(0xFF1769E0);
const _canvas = Color(0xFFF4F7FB);
const _sampleJobIssueTitle = 'Switchboard issue';
const _sampleJobCustomerDescription =
    'The main switch sparked and stopped working.';
const _sampleJobCustomerPhoneNumber = '+917558504842';

String _formatDemoWithdrawalDate(String? value) {
  final date = value == null ? null : DateTime.tryParse(value);
  if (date == null) return 'Date unavailable';
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await FixoraTechnicianCloud.initialize();
  } catch (_) {
    // The technician app can still open saved work when the device is offline.
  }
  runApp(const FixoraApp());
}

class FixoraApp extends StatelessWidget {
  const FixoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fixora Technician Partner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: _blue),
        fontFamily: 'Roboto',
      ),
      home: const ProfessionalHomePage(),
    );
  }
}

class CompletedDemoJob {
  const CompletedDemoJob({
    required this.customerDescription,
    required this.estimateTotal,
    required this.serviceCharges,
    required this.partsTotal,
    required this.inspectionFeeCredit,
    required this.balanceCollected,
    required this.paymentMethod,
    this.repairs = const [],
    this.completionNote = '',
    this.beforeWorkPhotoPaths = const [],
    this.afterWorkPhotoPaths = const [],
    this.beforeWorkPhotos = const [],
    this.afterWorkPhotos = const [],
    this.issueTitle = _sampleJobIssueTitle,
    this.customerName = 'Mrs. Sharma',
    this.serviceArea = 'Indiranagar',
    this.completedAt,
    this.isSampleDemo = false,
    this.voiceNotePath,
    this.voiceNoteDurationMs,
  });

  final String customerDescription;
  final int estimateTotal;
  final int serviceCharges;
  final int partsTotal;
  final int inspectionFeeCredit;
  final int balanceCollected;
  final String paymentMethod;
  final List<CompletedRepairLine> repairs;
  final String completionNote;
  final List<String> beforeWorkPhotoPaths;
  final List<String> afterWorkPhotoPaths;
  final List<Uint8List> beforeWorkPhotos;
  final List<Uint8List> afterWorkPhotos;
  final String issueTitle;
  final String customerName;
  final String serviceArea;
  final DateTime? completedAt;
  final bool isSampleDemo;
  final String? voiceNotePath;
  final int? voiceNoteDurationMs;

  int get commissionEstimate => serviceCharges * 12 ~/ 100;
  int get technicianNetEstimate => estimateTotal - commissionEstimate;
}

class CompletedVoiceNotePlayer extends StatefulWidget {
  const CompletedVoiceNotePlayer({
    super.key,
    required this.path,
    this.durationMs,
  });

  final String path;
  final int? durationMs;

  @override
  State<CompletedVoiceNotePlayer> createState() =>
      _CompletedVoiceNotePlayerState();
}

class _CompletedVoiceNotePlayerState extends State<CompletedVoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playing = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
      } else {
        final source = kIsWeb
            ? UrlSource(widget.path)
            : DeviceFileSource(widget.path);
        await _player.play(source);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This voice note is no longer available.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final seconds = ((widget.durationMs ?? 0) / 1000).round();
    final durationLabel =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FBF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4EEDF)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _toggle,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: const Color(0xFF168A59),
              size: 30,
            ),
          ),
          const SizedBox(width: 3),
          const Expanded(
            child: Text(
              'Technician voice note',
              style: TextStyle(color: _navy, fontWeight: FontWeight.w700),
            ),
          ),
          Text(durationLabel, style: const TextStyle(color: Color(0xFF718096))),
        ],
      ),
    );
  }
}

Map<String, Object?> _completedDemoJobToJson(CompletedDemoJob job) => {
  'customerDescription': job.customerDescription,
  'estimateTotal': job.estimateTotal,
  'serviceCharges': job.serviceCharges,
  'partsTotal': job.partsTotal,
  'inspectionFeeCredit': job.inspectionFeeCredit,
  'balanceCollected': job.balanceCollected,
  'paymentMethod': job.paymentMethod,
  'repairs': job.repairs.map((repair) => repair.toJson()).toList(),
  'completionNote': job.completionNote,
  'beforeWorkPhotoPaths': job.beforeWorkPhotoPaths,
  'afterWorkPhotoPaths': job.afterWorkPhotoPaths,
  'issueTitle': job.issueTitle,
  'customerName': job.customerName,
  'serviceArea': job.serviceArea,
  'completedAt': job.completedAt?.toIso8601String(),
  'isSampleDemo': job.isSampleDemo,
  // Browser blob URLs are only valid for the active session.
  'voiceNotePath': kIsWeb ? null : job.voiceNotePath,
  'voiceNoteDurationMs': kIsWeb ? null : job.voiceNoteDurationMs,
};

CompletedDemoJob _completedDemoJobFromJson(
  Map<String, dynamic> data, {
  List<String> beforePaths = const [],
  List<String> afterPaths = const [],
  List<Uint8List> beforePhotos = const [],
  List<Uint8List> afterPhotos = const [],
}) {
  final description =
      data['customerDescription'] as String? ?? _sampleJobCustomerDescription;
  final repairs = (data['repairs'] as List<dynamic>? ?? [])
      .whereType<Map<String, dynamic>>()
      .map(CompletedRepairLine.fromJson)
      .toList();
  return CompletedDemoJob(
    customerDescription: description,
    estimateTotal: (data['estimateTotal'] as num?)?.toInt() ?? 0,
    serviceCharges: (data['serviceCharges'] as num?)?.toInt() ?? 0,
    partsTotal: (data['partsTotal'] as num?)?.toInt() ?? 0,
    inspectionFeeCredit: (data['inspectionFeeCredit'] as num?)?.toInt() ?? 0,
    balanceCollected: (data['balanceCollected'] as num?)?.toInt() ?? 0,
    paymentMethod: data['paymentMethod'] as String? ?? 'Cash',
    repairs: repairs,
    completionNote: data['completionNote'] as String? ?? '',
    beforeWorkPhotoPaths: beforePaths,
    afterWorkPhotoPaths: afterPaths,
    beforeWorkPhotos: beforePhotos,
    afterWorkPhotos: afterPhotos,
    issueTitle: _resolvedJobIssueTitle(
      savedTitle: data['issueTitle'] as String?,
      problemNames: repairs.map((repair) => repair.problem),
      customerDescription: description,
    ),
    customerName: data['customerName'] as String? ?? 'Mrs. Sharma',
    serviceArea: data['serviceArea'] as String? ?? 'Indiranagar',
    completedAt: DateTime.tryParse(data['completedAt'] as String? ?? ''),
    isSampleDemo: data['isSampleDemo'] as bool? ?? false,
    voiceNotePath: data['voiceNotePath'] as String?,
    voiceNoteDurationMs: (data['voiceNoteDurationMs'] as num?)?.toInt(),
  );
}

class CompletedRepairLine {
  const CompletedRepairLine({
    required this.problem,
    required this.diagnosis,
    required this.action,
    required this.quantity,
    required this.unitLabel,
    required this.serviceCharge,
    required this.partsTotal,
    required this.partDescription,
  });

  final String problem;
  final String diagnosis;
  final String action;
  final int quantity;
  final String unitLabel;
  final int serviceCharge;
  final int partsTotal;
  final String partDescription;

  int get total => serviceCharge + partsTotal;

  Map<String, Object> toJson() => {
    'problem': problem,
    'diagnosis': diagnosis,
    'action': action,
    'quantity': quantity,
    'unitLabel': unitLabel,
    'serviceCharge': serviceCharge,
    'partsTotal': partsTotal,
    'partDescription': partDescription,
  };

  factory CompletedRepairLine.fromJson(Map<String, dynamic> json) =>
      CompletedRepairLine(
        problem: json['problem'] as String? ?? '',
        diagnosis: json['diagnosis'] as String? ?? '',
        action: json['action'] as String? ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        unitLabel: json['unitLabel'] as String? ?? 'per job',
        serviceCharge: (json['serviceCharge'] as num?)?.toInt() ?? 0,
        partsTotal: (json['partsTotal'] as num?)?.toInt() ?? 0,
        partDescription: json['partDescription'] as String? ?? '',
      );
}

String _resolvedJobIssueTitle({
  String? savedTitle,
  Iterable<String> problemNames = const [],
  String customerDescription = '',
}) {
  final problems = problemNames
      .map((problem) => problem.trim())
      .where((problem) => problem.isNotEmpty)
      .toSet()
      .toList();
  if (problems.isNotEmpty) {
    final titles = problems.map(_shortRepairTitle).toList();
    return titles.length == 1
        ? titles.first
        : '${titles.first} + ${titles.length - 1} more';
  }

  if (savedTitle != null &&
      savedTitle.trim().isNotEmpty &&
      savedTitle != _sampleJobIssueTitle) {
    return savedTitle.trim();
  }

  final description = customerDescription.toLowerCase();
  if (description.contains('mcb') || description.contains('breaker')) {
    return 'MCB repair';
  }
  if (description.contains('holder')) return 'Light holder repair';
  if (description.contains('fan')) return 'Fan repair';
  if (description.contains('light') ||
      description.contains('bulb') ||
      description.contains('tube')) {
    return 'Light repair';
  }
  if (description.contains('socket') || description.contains('outlet')) {
    return 'Socket repair';
  }
  if (description.contains('doorbell') || description.contains('bell')) {
    return 'Doorbell repair';
  }
  if (description.contains('board') || description.contains('panel')) {
    return 'Electrical board repair';
  }
  if (description.contains('switch')) return 'Switchboard issue';
  return 'Electrical repair';
}

String _shortRepairTitle(String problem) {
  final text = problem.toLowerCase();
  if (text.contains('mcb') || text.contains('breaker')) return 'MCB repair';
  if (text.contains('holder')) return 'Light holder repair';
  if (text.contains('fan')) return 'Fan repair';
  if (text.contains('light') ||
      text.contains('bulb') ||
      text.contains('tube')) {
    return 'Light repair';
  }
  if (text.contains('socket') || text.contains('outlet')) {
    return 'Socket repair';
  }
  if (text.contains('doorbell') || text.contains('bell')) {
    return 'Doorbell repair';
  }
  if (text.contains('board') || text.contains('panel')) {
    return 'Electrical board repair';
  }
  if (text.contains('switch')) return 'Switchboard issue';
  if (text.contains('wire') || text.contains('shock')) return 'Wiring repair';
  return problem;
}

class _FixoraNotification {
  const _FixoraNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.kind,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final String kind;
  final DateTime createdAt;
  final bool isRead;

  _FixoraNotification copyWith({bool? isRead}) => _FixoraNotification(
    id: id,
    title: title,
    message: message,
    kind: kind,
    createdAt: createdAt,
    isRead: isRead ?? this.isRead,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'kind': kind,
    'createdAt': createdAt.toIso8601String(),
    'isRead': isRead,
  };

  factory _FixoraNotification.fromJson(Map<String, dynamic> json) =>
      _FixoraNotification(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? 'Update',
        message: json['message'] as String? ?? '',
        kind: json['kind'] as String? ?? 'job',
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        isRead: json['isRead'] as bool? ?? false,
      );
}

class ProfessionalHomePage extends StatefulWidget {
  const ProfessionalHomePage({super.key});

  @override
  State<ProfessionalHomePage> createState() => _ProfessionalHomePageState();
}

class _ProfessionalHomePageState extends State<ProfessionalHomePage>
    with WidgetsBindingObserver {
  static const _savedStateKey = 'fixora_professional_demo_state';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  Timer? _saveTimer;
  bool _savedStateLoaded = false;
  bool _isOnline = false;
  int _selectedTab = 0;
  int _jobsFilter = 0;
  bool _jobAccepted = false;
  bool _jobPassed = false;
  bool _jobArrived = false;
  CompletedDemoJob? _completedJob;
  CompletedDemoJob? _directionsTestCompletedJob;
  List<CompletedDemoJob> _additionalCompletedJobs = [];
  String _profileName = 'Rahul Sharma';
  String _serviceArea = 'Indiranagar, Bengaluru';
  String _experience = '3+ years';
  String _payoutUpiId = '';
  List<Map<String, dynamic>> _demoWithdrawals = [];
  bool _profileAvailable = true;
  final Set<int> _workingDays = {1, 2, 3, 4, 5, 6};
  TimeOfDay _workdayStart = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _workdayEnd = const TimeOfDay(hour: 18, minute: 0);
  double _serviceRadiusKm = 8;
  final Set<String> _profileSkills = {
    'Electrical repairs',
    'Switches & sockets',
    'MCB & wiring',
    'Fans & lights',
  };
  final List<Uint8List> _workPhotos = [];
  final List<String> _workPhotoPaths = [];
  Uint8List? _certificatePhoto;
  String? _certificatePhotoPath;
  List<_FixoraNotification> _notifications = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadSavedState());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _saveTimer?.cancel();
      if (_savedStateLoaded) unawaited(_writeSavedState());
    }
  }

  int get _unreadNotificationCount =>
      _notifications.where((notification) => !notification.isRead).length;

  List<CompletedDemoJob> get _allCompletedJobs => [
    _completedJob,
    _directionsTestCompletedJob,
    ..._additionalCompletedJobs,
  ].whereType<CompletedDemoJob>().toList();

  List<({String id, CompletedDemoJob job})> get _completedJobEntries => [
    if (_completedJob != null) (id: 'FX-1042', job: _completedJob!),
    if (_directionsTestCompletedJob != null)
      (id: 'FX-1043', job: _directionsTestCompletedJob!),
    for (var index = 0; index < _additionalCompletedJobs.length; index++)
      (id: 'FX-${1044 + index}', job: _additionalCompletedJobs[index]),
  ];

  int get _completedJobsCount => _allCompletedJobs.length;

  int get _totalTechnicianEarnings => _allCompletedJobs.fold(
    0,
    (total, job) => total + job.technicianNetEstimate,
  );

  int get _demoWithdrawnTotal => _demoWithdrawals.fold(
    0,
    (total, withdrawal) =>
        total + ((withdrawal['amount'] as num?)?.toInt() ?? 0),
  );

  int get _demoAvailableBalance =>
      (_totalTechnicianEarnings - _demoWithdrawnTotal).clamp(0, 1 << 31);

  CompletedDemoJob? get _latestCompletedJob =>
      _additionalCompletedJobs.isNotEmpty
      ? _additionalCompletedJobs.last
      : _directionsTestCompletedJob ?? _completedJob;

  Future<void> _loadSavedState() async {
    var notificationHistoryNeedsCleanup = false;
    try {
      final raw = await _preferences.getString(_savedStateKey);
      if (raw != null) {
        final saved = jsonDecode(raw) as Map<String, dynamic>;
        final jobData = saved['completedJob'];
        final days = (saved['workingDays'] as List<dynamic>?)
            ?.whereType<num>()
            .map((day) => day.toInt())
            .toSet();
        final start = saved['workdayStart'] as List<dynamic>?;
        final end = saved['workdayEnd'] as List<dynamic>?;
        final allSavedNotifications =
            (saved['notifications'] as List<dynamic>? ?? [])
                .whereType<Map<String, dynamic>>()
                .map(_FixoraNotification.fromJson)
                .toList();
        final savedNotifications = allSavedNotifications
            .where(_isImportantNotification)
            .toList();
        notificationHistoryNeedsCleanup =
            savedNotifications.length != allSavedNotifications.length;
        final savedPhotoPaths =
            (saved['workPhotoPaths'] as List<dynamic>?)
                ?.whereType<String>()
                .toList() ??
            [];
        final loadedWorkPhotos = <Uint8List>[];
        final loadedWorkPhotoPaths = <String>[];
        for (final path in savedPhotoPaths) {
          final photo = await photo_storage.loadPhoto(path);
          if (photo != null) {
            loadedWorkPhotos.add(photo);
            loadedWorkPhotoPaths.add(path);
          }
        }
        final savedCertificatePath = saved['certificatePhotoPath'] as String?;
        final loadedCertificate = savedCertificatePath == null
            ? null
            : await photo_storage.loadPhoto(savedCertificatePath);
        final jobBeforePaths =
            (jobData is Map<String, dynamic>
                    ? jobData['beforeWorkPhotoPaths'] as List<dynamic>?
                    : null)
                ?.whereType<String>()
                .toList() ??
            [];
        final jobAfterPaths =
            (jobData is Map<String, dynamic>
                    ? jobData['afterWorkPhotoPaths'] as List<dynamic>?
                    : null)
                ?.whereType<String>()
                .toList() ??
            [];
        final loadedBeforePaths = <String>[];
        final loadedBeforePhotos = <Uint8List>[];
        for (final path in jobBeforePaths) {
          final photo = await photo_storage.loadPhoto(path);
          if (photo != null) {
            loadedBeforePaths.add(path);
            loadedBeforePhotos.add(photo);
          }
        }
        final loadedAfterPaths = <String>[];
        final loadedAfterPhotos = <Uint8List>[];
        for (final path in jobAfterPaths) {
          final photo = await photo_storage.loadPhoto(path);
          if (photo != null) {
            loadedAfterPaths.add(path);
            loadedAfterPhotos.add(photo);
          }
        }
        final directionsJobData = saved['directionsTestCompletedJob'];
        CompletedDemoJob? restoredDirectionsJob;
        if (directionsJobData is Map<String, dynamic>) {
          final beforePaths =
              (directionsJobData['beforeWorkPhotoPaths'] as List<dynamic>? ??
                      [])
                  .whereType<String>()
                  .toList();
          final afterPaths =
              (directionsJobData['afterWorkPhotoPaths'] as List<dynamic>? ?? [])
                  .whereType<String>()
                  .toList();
          final beforePhotos = <Uint8List>[];
          final validBeforePaths = <String>[];
          for (final path in beforePaths) {
            final photo = await photo_storage.loadPhoto(path);
            if (photo != null) {
              validBeforePaths.add(path);
              beforePhotos.add(photo);
            }
          }
          final afterPhotos = <Uint8List>[];
          final validAfterPaths = <String>[];
          for (final path in afterPaths) {
            final photo = await photo_storage.loadPhoto(path);
            if (photo != null) {
              validAfterPaths.add(path);
              afterPhotos.add(photo);
            }
          }
          restoredDirectionsJob = _completedDemoJobFromJson(
            directionsJobData,
            beforePaths: validBeforePaths,
            afterPaths: validAfterPaths,
            beforePhotos: beforePhotos,
            afterPhotos: afterPhotos,
          );
        }
        final additionalJobs =
            (saved['additionalCompletedJobs'] as List<dynamic>? ?? [])
                .whereType<Map<String, dynamic>>()
                .map(_completedDemoJobFromJson)
                .toList();
        if (!mounted) return;
        setState(() {
          _isOnline = saved['isOnline'] as bool? ?? false;
          _jobAccepted = saved['jobAccepted'] as bool? ?? false;
          _jobPassed = saved['jobPassed'] as bool? ?? false;
          _jobArrived = saved['jobArrived'] as bool? ?? false;
          _notifications = savedNotifications;
          _profileName = saved['profileName'] as String? ?? _profileName;
          _serviceArea = saved['serviceArea'] as String? ?? _serviceArea;
          _experience = saved['experience'] as String? ?? _experience;
          _payoutUpiId = saved['payoutUpiId'] as String? ?? '';
          _demoWithdrawals = (saved['demoWithdrawals'] as List<dynamic>? ?? [])
              .whereType<Map<String, dynamic>>()
              .toList();
          _profileAvailable = saved['profileAvailable'] as bool? ?? true;
          _serviceRadiusKm =
              (saved['serviceRadiusKm'] as num?)?.toDouble() ?? 8;
          _workingDays
            ..clear()
            ..addAll(days ?? {1, 2, 3, 4, 5, 6});
          _profileSkills
            ..clear()
            ..addAll(
              (saved['profileSkills'] as List<dynamic>?)?.whereType<String>() ??
                  {
                    'Electrical repairs',
                    'Switches & sockets',
                    'MCB & wiring',
                    'Fans & lights',
                  },
            );
          _workPhotos
            ..clear()
            ..addAll(loadedWorkPhotos);
          _workPhotoPaths
            ..clear()
            ..addAll(loadedWorkPhotoPaths);
          _certificatePhoto = loadedCertificate;
          _certificatePhotoPath = loadedCertificate == null
              ? null
              : savedCertificatePath;
          if (start != null && start.length == 2) {
            _workdayStart = TimeOfDay(
              hour: (start[0] as num).toInt(),
              minute: (start[1] as num).toInt(),
            );
          }
          if (end != null && end.length == 2) {
            _workdayEnd = TimeOfDay(
              hour: (end[0] as num).toInt(),
              minute: (end[1] as num).toInt(),
            );
          }
          if (jobData is Map<String, dynamic>) {
            final restoredRepairs = (jobData['repairs'] as List<dynamic>? ?? [])
                .whereType<Map<String, dynamic>>()
                .map(CompletedRepairLine.fromJson)
                .toList();
            final restoredDescription =
                jobData['customerDescription'] as String? ??
                _sampleJobCustomerDescription;
            _completedJob = CompletedDemoJob(
              customerDescription: restoredDescription,
              estimateTotal: (jobData['estimateTotal'] as num).toInt(),
              serviceCharges: (jobData['serviceCharges'] as num).toInt(),
              partsTotal: (jobData['partsTotal'] as num).toInt(),
              inspectionFeeCredit: (jobData['inspectionFeeCredit'] as num)
                  .toInt(),
              balanceCollected: (jobData['balanceCollected'] as num).toInt(),
              paymentMethod: jobData['paymentMethod'] as String,
              repairs: restoredRepairs,
              completionNote: jobData['completionNote'] as String? ?? '',
              issueTitle: _resolvedJobIssueTitle(
                savedTitle: jobData['issueTitle'] as String?,
                problemNames: restoredRepairs.map((repair) => repair.problem),
                customerDescription: restoredDescription,
              ),
              customerName: jobData['customerName'] as String? ?? 'Mrs. Sharma',
              serviceArea: jobData['serviceArea'] as String? ?? 'Indiranagar',
              completedAt: DateTime.tryParse(
                jobData['completedAt'] as String? ?? '',
              ),
              isSampleDemo: jobData['isSampleDemo'] as bool? ?? false,
              beforeWorkPhotoPaths: loadedBeforePaths,
              afterWorkPhotoPaths: loadedAfterPaths,
              beforeWorkPhotos: loadedBeforePhotos,
              afterWorkPhotos: loadedAfterPhotos,
            );
            _jobsFilter = 2;
          }
          if (restoredDirectionsJob != null) {
            _directionsTestCompletedJob = restoredDirectionsJob;
            _jobsFilter = 2;
          }
          _additionalCompletedJobs = additionalJobs;
          if (additionalJobs.isNotEmpty) _jobsFilter = 2;
          if (_jobAccepted &&
              _completedJob == null &&
              _directionsTestCompletedJob == null &&
              _additionalCompletedJobs.isEmpty) {
            _jobsFilter = 1;
          }
        });
      }
    } catch (_) {
      // Keep the default demo profile if saved data is missing or unreadable.
    } finally {
      _savedStateLoaded = true;
      if (mounted) {
        if (notificationHistoryNeedsCleanup) _scheduleSavedStateWrite();
        _notifyPendingDemoJobIfNeeded();
      }
    }
  }

  bool _isImportantNotification(_FixoraNotification notification) {
    if (!{
      'new_job',
      'complete',
      'job_completed',
      'withdrawal',
    }.contains(notification.kind)) {
      return false;
    }
    final content = '${notification.title} ${notification.message}'
        .toLowerCase();
    return !content.contains('test') &&
        !content.contains('reusable') &&
        !content.contains('parts-flow');
  }

  void _notifyPendingDemoJobIfNeeded() {
    if (!_isOnline || _jobAccepted || _jobPassed) return;
    final alreadyNotified = _notifications.any(
      (notification) =>
          notification.kind == 'new_job' &&
          notification.message.contains('FX-1042'),
    );
    if (alreadyNotified) return;
    _addNotification(
      title: 'New job request',
      message:
          'Switchboard repair request FX-1042 is available near Indiranagar.',
      kind: 'new_job',
    );
  }

  void _scheduleSavedStateWrite() {
    if (!_savedStateLoaded) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), () {
      unawaited(_writeSavedState());
    });
  }

  void _addNotification({
    required String title,
    required String message,
    required String kind,
  }) {
    if (!{
      'new_job',
      'complete',
      'job_completed',
      'withdrawal',
    }.contains(kind)) {
      return;
    }
    setState(() {
      _notifications.insert(
        0,
        _FixoraNotification(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          message: message,
          kind: kind,
          createdAt: DateTime.now(),
        ),
      );
      if (_notifications.length > 50) {
        _notifications = _notifications.take(50).toList();
      }
    });
    _scheduleSavedStateWrite();
  }

  void _acceptDemoRequest() {
    setState(() {
      _jobAccepted = true;
      _jobPassed = false;
      _jobsFilter = 1;
    });
    _scheduleSavedStateWrite();
  }

  void _passDemoRequest() {
    setState(() {
      _jobPassed = true;
      _jobAccepted = false;
    });
    _scheduleSavedStateWrite();
  }

  void _openNotificationCenter() {
    final readNotifications = _notifications
        .map((notification) => notification.copyWith(isRead: true))
        .toList();
    if (_unreadNotificationCount > 0) {
      setState(() => _notifications = readNotifications);
      _scheduleSavedStateWrite();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _NotificationCenterPage(notifications: readNotifications),
      ),
    );
  }

  Future<void> _editPayoutUpi() async {
    final controller = TextEditingController(text: _payoutUpiId);
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Demo payout UPI'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter a sample UPI ID to preview the payout flow. This demo saves it only on this device and does not connect to a bank or transfer money.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'UPI ID',
                  hintText: 'name@bank',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final upi = value?.trim() ?? '';
                  return RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z0-9.-]{2,}$')
                          .hasMatch(upi)
                      ? null
                      : 'Enter a UPI ID such as name@bank';
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, controller.text.trim());
              }
            },
            child: const Text('Save on this device'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    setState(() => _payoutUpiId = result);
    _scheduleSavedStateWrite();
  }

  Future<void> _requestDemoWithdrawal() async {
    if (_payoutUpiId.isEmpty) {
      await _editPayoutUpi();
      if (_payoutUpiId.isEmpty || !mounted) return;
    }
    if (_demoAvailableBalance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There is no demo balance to request.')),
      );
      return;
    }
    final amount = _demoAvailableBalance;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request demo withdrawal?'),
        content: Text(
          'Create a sample request for ₹$amount to $_payoutUpiId? No money will move; this is stored only in the app demo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Create demo request'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _demoWithdrawals.insert(0, {
        'amount': amount,
        'upiId': _payoutUpiId,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Demo request',
      });
    });
    _addNotification(
      title: 'Withdrawal request submitted',
      message: '₹$amount withdrawal request was submitted to $_payoutUpiId.',
      kind: 'withdrawal',
    );
    _scheduleSavedStateWrite();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Demo withdrawal request added to history.'),
      ),
    );
  }

  Future<void> _writeSavedState() async {
    final job = _completedJob;
    final saved = <String, Object?>{
      'isOnline': _isOnline,
      'jobAccepted': _jobAccepted,
      'jobPassed': _jobPassed,
      'jobArrived': _jobArrived,
      'profileName': _profileName,
      'serviceArea': _serviceArea,
      'experience': _experience,
      'payoutUpiId': _payoutUpiId,
      'demoWithdrawals': _demoWithdrawals,
      'profileAvailable': _profileAvailable,
      'workingDays': _workingDays.toList(),
      'workdayStart': [_workdayStart.hour, _workdayStart.minute],
      'workdayEnd': [_workdayEnd.hour, _workdayEnd.minute],
      'serviceRadiusKm': _serviceRadiusKm,
      'profileSkills': _profileSkills.toList(),
      'workPhotoPaths': _workPhotoPaths,
      'certificatePhotoPath': _certificatePhotoPath,
      'notifications': _notifications
          .map((notification) => notification.toJson())
          .toList(),
      'completedJob': job == null ? null : _completedDemoJobToJson(job),
      'directionsTestCompletedJob': _directionsTestCompletedJob == null
          ? null
          : _completedDemoJobToJson(_directionsTestCompletedJob!),
      'additionalCompletedJobs': _additionalCompletedJobs
          .map(_completedDemoJobToJson)
          .toList(),
    };
    try {
      await _preferences.setString(_savedStateKey, jsonEncode(saved));
    } catch (_) {
      // The app remains usable even if local storage is temporarily unavailable.
    }
  }

  void _persistSavedStateNow() {
    _saveTimer?.cancel();
    if (_savedStateLoaded) unawaited(_writeSavedState());
  }

  int get _profileCompletion =>
      40 +
      (_serviceArea.isNotEmpty ? 15 : 0) +
      (_experience.isNotEmpty ? 10 : 0) +
      (_profileSkills.isNotEmpty ? 20 : 0) +
      (_profileAvailable ? 15 : 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _selectedTab == 0
            ? _buildHome()
            : _selectedTab == 1
            ? _buildJobs()
            : _selectedTab == 2
            ? _buildEarnings()
            : _buildProfile(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        backgroundColor: Colors.white,
        indicatorColor: _blue.withValues(alpha: 0.11),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Jobs',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Earnings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildProfile() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        const Text(
          'Your profile',
          style: TextStyle(
            color: _navy,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Your professional details and account setup.',
          style: TextStyle(color: Color(0xFF718096), fontSize: 14),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE7ECF2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Profile strength',
                      style: TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '$_profileCompletion%',
                    style: const TextStyle(
                      color: _blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: _profileCompletion / 100,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFEAF1FF),
                  color: _blue,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                _profileCompletion == 100 ? 'Your demo profile is complete.' : 'Add service details and skills to help customers choose you.',
                style: const TextStyle(color: Color(0xFF718096), fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE7ECF2)),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: _editProfile,
                borderRadius: BorderRadius.circular(32),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFEAF1FF),
                  child: const Icon(Icons.edit, color: _blue, size: 25),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _profileName,
                      style: TextStyle(
                        color: _navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Electrician  ·  Fixora Technician Partner',
                      style: TextStyle(color: Color(0xFF718096), fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit profile',
                onPressed: _editProfile,
                icon: const Icon(Icons.edit_outlined, color: _blue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Service details',
          icon: Icons.electrical_services_outlined,
          children: [
            _ProfileInfoRow(
              icon: Icons.location_on_outlined,
              label: 'Service area',
              value: _serviceArea,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _editProfile,
                icon: const Icon(Icons.edit_location_alt_outlined, size: 17),
                label: const Text('Edit service details'),
              ),
            ),
            const Divider(height: 12),
            _ProfileInfoRow(
              icon: Icons.work_outline,
              label: 'Experience',
              value: _experience,
            ),
            const Divider(height: 20),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Available for new jobs',
                style: TextStyle(
                  color: _navy,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                _profileAvailable
                    ? 'Customers can send you requests'
                    : 'You are hidden from new requests',
                style: const TextStyle(fontSize: 11),
              ),
              value: _profileAvailable,
              activeTrackColor: const Color(0xFF219653),
              onChanged: (value) {
                setState(() => _profileAvailable = value);
                _scheduleSavedStateWrite();
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Working hours',
          icon: Icons.calendar_month_outlined,
          children: [
            const Text(
              'Choose the days and times customers can request a visit.',
              style: TextStyle(color: Color(0xFF718096), fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (index) {
                final day = index + 1;
                const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                final selected = _workingDays.contains(day);
                return InkWell(
                  onTap: () {
                    setState(() {
                      selected
                          ? _workingDays.remove(day)
                          : _workingDays.add(day);
                    });
                    _scheduleSavedStateWrite();
                  },
                  borderRadius: BorderRadius.circular(22),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? _blue : const Color(0xFFF1F5FA),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : const Color(0xFF718096),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _timeButton(
                    'START',
                    _workdayStart,
                    () => _chooseWorkTime(start: true),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(
                    Icons.arrow_forward,
                    size: 17,
                    color: Color(0xFF718096),
                  ),
                ),
                Expanded(
                  child: _timeButton(
                    'END',
                    _workdayEnd,
                    () => _chooseWorkTime(start: false),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Service radius',
          icon: Icons.radar_outlined,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Text(
                    'Maximum distance you’re willing to travel from your service area.',
                    style: TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${_serviceRadiusKm.round()} km',
                  style: const TextStyle(
                    color: _blue,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            Slider(
              value: _serviceRadiusKm,
              min: 1,
              max: 20,
              divisions: 19,
              label: '${_serviceRadiusKm.round()} km',
              activeColor: _blue,
              onChanged: (value) {
                setState(() => _serviceRadiusKm = value);
                _scheduleSavedStateWrite();
              },
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '1 km',
                  style: TextStyle(color: Color(0xFF718096), fontSize: 10),
                ),
                Text(
                  '20 km',
                  style: TextStyle(color: Color(0xFF718096), fontSize: 10),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Skills and services',
          icon: Icons.handyman_outlined,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  [
                        'Electrical repairs',
                        'Switches & sockets',
                        'MCB & wiring',
                        'Fans & lights',
                        'Inverter setup',
                        'Doorbell & wiring',
                      ]
                      .map(
                        (skill) => FilterChip(
                          label: Text(skill),
                          selected: _profileSkills.contains(skill),
                          onSelected: (selected) {
                            setState(() {
                              selected
                                  ? _profileSkills.add(skill)
                                  : _profileSkills.remove(skill);
                            });
                            _scheduleSavedStateWrite();
                          },
                          backgroundColor: const Color(0xFFF1F5FA),
                          selectedColor: const Color(0xFFEAF1FF),
                          checkmarkColor: _blue,
                          side: const BorderSide(color: Color(0xFFE7ECF2)),
                          labelStyle: const TextStyle(
                            color: _navy,
                            fontSize: 11,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      )
                      .toList(),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap skills to choose which work you take.',
              style: TextStyle(color: Color(0xFF718096), fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Work photo gallery',
          icon: Icons.photo_library_outlined,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _workPhotos.isEmpty
                        ? 'Show customers examples of your repair work.'
                        : '${_workPhotos.length} work ${_workPhotos.length == 1 ? 'photo' : 'photos'} added',
                    style: const TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _addWorkPhotos,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 18,
                  ),
                  label: const Text('Add photos'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_workPhotos.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F8FB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE7ECF2)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: _blue, size: 30),
                    SizedBox(height: 8),
                    Text(
                      'Your repair work, on display',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Add clear photos without customer details in the frame.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF718096), fontSize: 11),
                    ),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _workPhotos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.12,
                ),
                itemBuilder: (context, index) {
                  final photo = _workPhotos[index];
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Material(
                          color: const Color(0xFFF1F5FA),
                          child: InkWell(
                            onTap: () => _previewWorkPhoto(photo),
                            child: Image.memory(photo, fit: BoxFit.cover),
                          ),
                        ),
                        Positioned(
                          left: 7,
                          bottom: 7,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: .58),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Repair ${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton.filledTonal(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Remove photo',
                            onPressed: () => _removeWorkPhoto(index),
                            icon: const Icon(Icons.close, size: 16),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 6),
            Text(
              kIsWeb
                  ? 'Photos stay available in this browser session.'
                  : 'Photos are saved on this device and are not uploaded.',
              style: const TextStyle(color: Color(0xFF718096), fontSize: 10),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Verification',
          icon: Icons.verified_user_outlined,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Verification checklist',
                    style: TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                Text(
                  _certificatePhoto == null
                      ? '1 of 2 done'
                      : '2 of 2 documents added',
                  style: const TextStyle(
                    color: _blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _certificatePhoto == null ? .5 : 1,
                minHeight: 6,
                backgroundColor: const Color(0xFFEAF1FF),
                color: _blue,
              ),
            ),
            const SizedBox(height: 14),
            _verificationStep(
              icon: Icons.phone_android,
              title: 'Mobile number',
              detail: 'Demo account marked as verified',
              status: 'VERIFIED',
              statusColor: const Color(0xFF219653),
              done: true,
            ),
            const Divider(height: 22),
            _verificationStep(
              icon: Icons.badge_outlined,
              title: 'Identity check',
              detail: 'Required before activating a real account',
              status: 'NOT STARTED',
              statusColor: const Color(0xFFB77900),
              onTap: _showIdentityRequirements,
              actionLabel: 'View steps',
            ),
            const Divider(height: 22),
            _verificationStep(
              icon: Icons.workspace_premium_outlined,
              title: 'Trade certificate',
              detail: _certificatePhoto == null
                  ? 'Optional · add a certificate or training proof'
                  : 'Image attached · pending secure review',
              status: _certificatePhoto == null ? 'OPTIONAL' : 'ADDED',
              statusColor: _certificatePhoto == null
                  ? const Color(0xFF718096)
                  : _blue,
              onTap: _certificatePhoto == null
                  ? _addCertificatePhoto
                  : _previewCertificate,
              actionLabel: _certificatePhoto == null
                  ? 'Add image'
                  : 'View image',
            ),
            if (_certificatePhoto != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _removeCertificatePhoto,
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Remove attachment'),
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Demo only: adding an image does not submit or verify your identity. Secure review will be connected later.',
              style: TextStyle(
                color: Color(0xFF718096),
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _profileCard(
          title: 'Payout account',
          icon: Icons.account_balance_outlined,
          children: [
            const Text(
              'Set a sample UPI ID and preview a withdrawal request. No bank connection or real transfer is made.',
              style: TextStyle(
                color: Color(0xFF526579),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    _payoutUpiId.isEmpty
                        ? Icons.account_balance_wallet_outlined
                        : Icons.check_circle_outline,
                    color: _payoutUpiId.isEmpty
                        ? const Color(0xFF718096)
                        : const Color(0xFF219653),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _payoutUpiId.isEmpty
                              ? 'No demo UPI set'
                              : _payoutUpiId,
                          style: const TextStyle(
                            color: _navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Stored locally on this device',
                          style: TextStyle(
                            color: Color(0xFF718096),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _editPayoutUpi,
                    child: Text(_payoutUpiId.isEmpty ? 'Set up' : 'Edit'),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Demo only: payout requests are saved on this device and do not send money.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF718096),
            fontSize: 11,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Future<void> _editProfile() async {
    final nameController = TextEditingController(text: _profileName);
    final areaController = TextEditingController(text: _serviceArea);
    final experienceController = TextEditingController(text: _experience);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD5DDE7),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Edit professional profile',
                style: TextStyle(
                  color: _navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              _profileEditField('Display name', nameController),
              const SizedBox(height: 12),
              _profileEditField('Service area', areaController),
              const SizedBox(height: 12),
              _profileEditField(
                'Experience (e.g. 3+ years)',
                experienceController,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('Save profile'),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Profile details are saved on this device. Account sync will be added later.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF718096), fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _profileName = nameController.text.trim().isEmpty
            ? 'Technician'
            : nameController.text.trim();
        _serviceArea = areaController.text.trim();
        _experience = experienceController.text.trim();
      });
      _scheduleSavedStateWrite();
    }
    nameController.dispose();
    areaController.dispose();
    experienceController.dispose();
  }

  Widget _profileEditField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: const Color(0xFFF6F8FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Future<void> _addWorkPhotos() async {
    final remaining = 12 - _workPhotos.length;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can add up to 12 work photos.')),
      );
      return;
    }
    try {
      final selected = await ImagePicker().pickMultiImage(
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
        limit: remaining,
      );
      if (!mounted || selected.isEmpty) return;
      final photos = <Uint8List>[];
      for (final file in selected.take(remaining)) {
        photos.add(await file.readAsBytes());
      }
      if (!mounted) return;
      final paths = <String>[];
      for (final photo in photos) {
        final path = await photo_storage.savePhoto(photo, 'work');
        if (path != null) paths.add(path);
      }
      if (!mounted) return;
      setState(() {
        _workPhotos.addAll(photos);
        _workPhotoPaths.addAll(paths);
      });
      _scheduleSavedStateWrite();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open photos. Please try again.'),
        ),
      );
    }
  }

  Future<void> _addCertificatePhoto() async {
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (selected == null || !mounted) return;
      final photo = await selected.readAsBytes();
      if (!mounted) return;
      final path = await photo_storage.savePhoto(photo, 'certificate');
      if (!mounted) return;
      setState(() {
        _certificatePhoto = photo;
        _certificatePhotoPath = path;
      });
      _scheduleSavedStateWrite();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not attach that image. Please try again.'),
        ),
      );
    }
  }

  Future<void> _removeWorkPhoto(int index) async {
    if (index < 0 || index >= _workPhotos.length) return;
    final path = index < _workPhotoPaths.length ? _workPhotoPaths[index] : null;
    if (path != null) await photo_storage.deletePhoto(path);
    if (!mounted) return;
    setState(() {
      _workPhotos.removeAt(index);
      if (index < _workPhotoPaths.length) _workPhotoPaths.removeAt(index);
    });
    _scheduleSavedStateWrite();
  }

  Future<void> _removeCertificatePhoto() async {
    final path = _certificatePhotoPath;
    if (path != null) await photo_storage.deletePhoto(path);
    if (!mounted) return;
    setState(() {
      _certificatePhoto = null;
      _certificatePhotoPath = null;
    });
    _scheduleSavedStateWrite();
  }

  Future<void> _showIdentityRequirements() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.shield_outlined, color: _blue, size: 30),
        title: const Text('Identity verification'),
        content: const Text(
          'A real account will need to confirm the technician’s identity through Fixora’s secure verification provider. The connection is not set up in this demo, so don’t enter or upload identity documents here.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _previewCertificate() async {
    final photo = _certificatePhoto;
    if (photo != null) await _previewWorkPhoto(photo);
  }

  Widget _verificationStep({
    required IconData icon,
    required String title,
    required String detail,
    required String status,
    required Color statusColor,
    VoidCallback? onTap,
    String? actionLabel,
    bool done = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(done ? Icons.check : icon, color: statusColor, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: const TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
              if (actionLabel != null && onTap != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.only(top: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      actionLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _previewWorkPhoto(Uint8List photo) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(child: InteractiveViewer(child: Image.memory(photo))),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeButton(String label, TimeOfDay time, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F8FB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE7ECF2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time, size: 17, color: _blue),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .6,
                    ),
                  ),
                  Text(
                    time.format(context),
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.expand_more, size: 18, color: Color(0xFF718096)),
          ],
        ),
      ),
    );
  }

  Future<void> _chooseWorkTime({required bool start}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: start ? _workdayStart : _workdayEnd,
      helpText: start ? 'Choose start time' : 'Choose end time',
    );
    if (selected == null || !mounted) return;
    final startMinutes =
        (start ? selected : _workdayStart).hour * 60 +
        (start ? selected : _workdayStart).minute;
    final endMinutes =
        (start ? _workdayEnd : selected).hour * 60 +
        (start ? _workdayEnd : selected).minute;
    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time needs to be after start time.')),
      );
      return;
    }
    setState(() {
      if (start) {
        _workdayStart = selected;
      } else {
        _workdayEnd = selected;
      }
    });
    _scheduleSavedStateWrite();
  }

  Widget _profileCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _blue, size: 20),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildJobs() {
    final filters = [
      'Requests',
      'In progress',
      'Completed ($_completedJobsCount)',
    ];
    const filterColors = [
      Color(0xFFB77900),
      Color(0xFF1769E0),
      Color(0xFF219653),
    ];
    const filterTints = [
      Color(0xFFFFF3DA),
      Color(0xFFEAF1FF),
      Color(0xFFEAF8F0),
    ];
    const filterIcons = [
      Icons.pending_actions_outlined,
      Icons.handyman_outlined,
      Icons.task_alt_outlined,
    ];
    final hasRequest = !_jobAccepted && !_jobPassed;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text(
                'Your jobs',
                style: TextStyle(
                  color: _navy,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Manage requests and keep work moving.',
                style: TextStyle(color: Color(0xFF718096), fontSize: 14),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EDF4),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: List.generate(
                    filters.length,
                    (index) => Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _jobsFilter = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: _jobsFilter == index
                                ? filterTints[index]
                                : Colors.transparent,
                            border: _jobsFilter == index
                                ? Border.all(
                                    color: filterColors[index].withValues(
                                      alpha: 0.22,
                                    ),
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: _jobsFilter == index
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.06,
                                      ),
                                      blurRadius: 5,
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  filterIcons[index],
                                  size: 15,
                                  color: _jobsFilter == index
                                      ? filterColors[index]
                                      : const Color(0xFF718096),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  filters[index],
                                  style: TextStyle(
                                    color: _jobsFilter == index
                                        ? filterColors[index]
                                        : const Color(0xFF718096),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (_jobsFilter == 0 && hasRequest) _requestJobCard(),
              if (_jobsFilter == 0 && hasRequest) const SizedBox(height: 14),
              if (_jobsFilter == 0) _partnerWorkflowTestJobCard(),
              if (_jobsFilter == 1 && _jobAccepted && _completedJob == null)
                _activeJobCard(),
              if (_jobsFilter == 1 && (!_jobAccepted || _completedJob != null))
                _emptyJobs(
                  Icons.route_outlined,
                  'No active jobs',
                  'Accepted jobs that are still in progress appear here.',
                ),
              if (_jobsFilter == 2 && _completedJobsCount == 0)
                _emptyJobs(
                  Icons.task_alt_outlined,
                  'No completed jobs yet',
                  'Completed work will be listed here.',
                ),
              if (_jobsFilter == 2)
                for (
                  var index = 0;
                  index < _completedJobEntries.length;
                  index++
                ) ...[
                  if (index > 0) const SizedBox(height: 14),
                  _completedJobCard(
                    _completedJobEntries[index].job,
                    jobId: _completedJobEntries[index].id,
                  ),
                ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _partnerWorkflowTestJobCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3DA),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'PARTS-FLOW TEST',
              style: TextStyle(
                color: Color(0xFFB77900),
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          _jobTitleRow(title: 'Switchboard parts replacement'),
          const SizedBox(height: 10),
          const Text(
            'Try the complete sequence: inspect, send an estimate, approve it, find a partner shop, confirm parts, and finish the repair.',
            style: TextStyle(
              color: Color(0xFF718096),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openPartnerWorkflowTestJob,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Start parts-flow job'),
              style: FilledButton.styleFrom(backgroundColor: _blue),
            ),
          ),
        ],
      ),
    );
  }

  void _openPartnerWorkflowTestJob() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobDetailsPage(
          initialArrived: false,
          jobNumber: 'FX-TEST',
          onArrivalChanged: (arrived) {
            // Arrival is a job progress update, not an important alert.
          },
          onJobCompleted: (job) {
            setState(() {
              _additionalCompletedJobs = [..._additionalCompletedJobs, job];
              _selectedTab = 0;
            });
            _persistSavedStateNow();
          },
        ),
      ),
    );
  }

  void _openCompletedJobDetails(CompletedDemoJob job, String jobId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompletedJobDetailsPage(jobId: jobId, job: job),
      ),
    );
  }

  Widget _completedJobCard(CompletedDemoJob job, {String jobId = 'FX-1042'}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => _openCompletedJobDetails(job, jobId),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE7ECF2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF8F0),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'COMPLETED',
                      style: TextStyle(
                        color: Color(0xFF219653),
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Job #$jobId',
                    style: const TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _jobTitleRow(title: job.issueTitle),
              const SizedBox(height: 10),
              _detailLine(
                Icons.person_outline,
                '${job.customerName} · ${job.serviceArea}',
              ),
              if (job.completedAt != null) ...[
                const SizedBox(height: 6),
                _detailLine(
                  Icons.event_outlined,
                  'Completed · ${_formatDemoWithdrawalDate(job.completedAt!.toIso8601String())}',
                ),
              ],
              const Divider(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Technician earnings (estimate)',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '₹${job.technicianNetEstimate}',
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF718096),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Text(
                'Tap to view job history',
                style: TextStyle(color: Color(0xFF718096), fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEarnings() {
    final jobs = _completedJobEntries;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      children: [
        const Text(
          'Earnings',
          style: TextStyle(
            color: _navy,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'A simple view of completed work and demo payouts.',
          style: TextStyle(color: Color(0xFF718096), fontSize: 14),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [_navy, Color(0xFF174A76)]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ESTIMATED TAKE-HOME',
                style: TextStyle(
                  color: Color(0xFFB9D0E5),
                  fontSize: 11,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '₹$_totalTechnicianEarnings',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                jobs.isEmpty
                    ? 'Complete a job to see its earnings breakdown.'
                    : 'From ${jobs.length} completed ${jobs.length == 1 ? 'job' : 'jobs'}.',
                style: const TextStyle(
                  color: Color(0xFFB9D0E5),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (jobs.isEmpty)
          _emptyJobs(
            Icons.account_balance_wallet_outlined,
            'No earnings yet',
            'Completed and paid jobs will appear here.',
          )
        else
          for (var index = 0; index < jobs.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            _earningsBreakdown(jobs[index].job, jobs[index].id),
          ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE7ECF2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Demo payout balance',
                      style: TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Text(
                    '₹$_demoAvailableBalance',
                    style: const TextStyle(
                      color: _blue,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                _payoutUpiId.isEmpty
                    ? 'Set a demo UPI ID in Profile to preview withdrawal.'
                    : 'Destination: $_payoutUpiId',
                style: const TextStyle(color: Color(0xFF718096), fontSize: 11),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _requestDemoWithdrawal,
                  icon: const Icon(Icons.north_east_rounded),
                  label: const Text('Withdraw demo earnings'),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Demo only · no money is transferred.',
                style: TextStyle(color: Color(0xFF718096), fontSize: 10),
              ),
              if (_demoWithdrawals.isNotEmpty) ...[
                const Divider(height: 24),
                const Text(
                  'Request history',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final withdrawal in _demoWithdrawals)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.north_east_rounded,
                          color: _blue,
                          size: 17,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '₹${(withdrawal['amount'] as num?)?.toInt() ?? 0} · ${withdrawal['upiId'] ?? ''}',
                                style: const TextStyle(
                                  color: _navy,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _formatDemoWithdrawalDate(
                                  withdrawal['createdAt'] as String?,
                                ),
                                style: const TextStyle(
                                  color: Color(0xFF718096),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          withdrawal['status'] as String? ?? 'Demo',
                          style: const TextStyle(
                            color: Color(0xFF9A6900),
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _earningsBreakdown(CompletedDemoJob job, String jobId) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Job #$jobId breakdown',
            style: const TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          _earningsLine('Repair and part total', job.estimateTotal),
          const SizedBox(height: 8),
          _earningsLine('Service charges', job.serviceCharges),
          const SizedBox(height: 8),
          _earningsLine('Parts', job.partsTotal),
          const Divider(height: 22),
          _earningsLine(
            'Illustrative platform fee (12% of service)',
            -job.commissionEstimate,
            color: const Color(0xFFB77900),
          ),
          const SizedBox(height: 8),
          _earningsLine(
            'Estimated technician earnings',
            job.technicianNetEstimate,
            bold: true,
          ),
          const Divider(height: 22),
          _earningsLine(
            'Inspection fee paid earlier (credit)',
            job.inspectionFeeCredit,
          ),
          const SizedBox(height: 8),
          _earningsLine(
            'Balance received by ${job.paymentMethod}',
            job.balanceCollected,
          ),
          const Divider(height: 22),
          _earningsLine(
            'Total customer payment',
            job.inspectionFeeCredit + job.balanceCollected,
            bold: true,
          ),
          const SizedBox(height: 12),
          const Text(
            'Demo calculation from the blueprint. Actual commission and payout rules will come from Fixora’s backend.',
            style: TextStyle(
              color: Color(0xFF718096),
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _earningsLine(
    String label,
    int amount, {
    bool bold = false,
    Color? color,
  }) {
    final text = amount < 0 ? '-₹${-amount}' : '₹$amount';
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color ?? const Color(0xFF526579),
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          text,
          style: TextStyle(
            color: color ?? _navy,
            fontSize: 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _requestJobCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3DA),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'NEW REQUEST',
                  style: TextStyle(
                    color: Color(0xFFB77900),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.near_me_outlined,
                size: 15,
                color: Color(0xFF718096),
              ),
              const SizedBox(width: 4),
              const Text(
                '1.2 km away',
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _jobTitleRow(),
          const SizedBox(height: 13),
          const Text(
            '“$_sampleJobCustomerDescription”',
            style: TextStyle(
              color: Color(0xFF526579),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          _detailLine(Icons.person_outline, 'Mrs. Sharma  ·  Indiranagar'),
          const SizedBox(height: 7),
          _detailLine(Icons.schedule_outlined, 'Express arrival  ·  Just now'),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    _passDemoRequest();
                  },
                  child: const Text('Pass'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () {
                    _acceptDemoRequest();
                  },
                  style: FilledButton.styleFrom(backgroundColor: _blue),
                  child: const Text('Accept request'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _activeJobCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'ACCEPTED',
                  style: TextStyle(
                    color: _blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                'Job #FX-1042',
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _jobTitleRow(),
          const SizedBox(height: 14),
          _detailLine(Icons.person_outline, 'Mrs. Sharma  ·  Indiranagar'),
          const SizedBox(height: 7),
          _detailLine(Icons.location_on_outlined, '1.2 km away'),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => JobDetailsPage(
                    initialArrived: _jobArrived,
                    onArrivalChanged: (arrived) {
                      setState(() => _jobArrived = arrived);
                      _persistSavedStateNow();
                    },
                    onJobCompleted: (job) {
                      setState(() {
                        _completedJob = job;
                        _selectedTab = 0;
                      });
                      _addNotification(
                        title: 'Job completed',
                        message: 'Job FX-1042 is complete. Earnings have been updated.',
                        kind: 'complete',
                      );
                      _persistSavedStateNow();
                    },
                  ),
                ),
              ),
              icon: const Icon(Icons.navigation_outlined),
              label: const Text('View job details'),
              style: FilledButton.styleFrom(backgroundColor: _blue),
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobTitleRow({String title = _sampleJobIssueTitle}) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF1FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.electrical_services_rounded,
            color: _blue,
            size: 25,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Electrical repair',
                style: TextStyle(color: Color(0xFF718096), fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailLine(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF718096)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF526579), fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _emptyJobs(IconData icon, String title, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: _blue.withValues(alpha: 0.75)),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _header(),
              const SizedBox(height: 22),
              _onlineCard(),
              const SizedBox(height: 18),
              _earningsCard(),
              const SizedBox(height: 23),
              _sectionHeading(
                'Today at a glance',
                'View history',
                () => setState(() => _selectedTab = 2),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      Icons.check_circle_outline,
                      'Completed',
                      '$_completedJobsCount',
                      const Color(0xFFE9F7EF),
                      const Color(0xFF219653),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      Icons.star_outline,
                      _completedJobsCount == 0
                          ? 'No ratings yet'
                          : 'Rating pending',
                      '—',
                      const Color(0xFFFFF5DF),
                      const Color(0xFFE59B00),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (_latestCompletedJob == null &&
                  !_jobAccepted &&
                  !_jobPassed) ...[
                _sectionHeading(
                  'New job request',
                  'See all',
                  () => setState(() => _selectedTab = 1),
                ),
                const SizedBox(height: 12),
                _jobRequestCard(),
                const SizedBox(height: 20),
              ] else if (_latestCompletedJob != null) ...[
                _sectionHeading(
                  'Completed jobs ($_completedJobsCount)',
                  'View all',
                  () => setState(() {
                    _jobsFilter = 2;
                    _selectedTab = 1;
                  }),
                ),
                const SizedBox(height: 12),
                _completedJobCard(
                  _latestCompletedJob!,
                  jobId: _completedJobEntries.last.id,
                ),
                const SizedBox(height: 14),
                _partnerWorkflowTestJobCard(),
                const SizedBox(height: 20),
              ] else if (_jobAccepted) ...[
                _sectionHeading(
                  'Job in progress',
                  'View job',
                  () => setState(() {
                    _jobsFilter = 1;
                    _selectedTab = 1;
                  }),
                ),
                const SizedBox(height: 12),
                _activeJobCard(),
                const SizedBox(height: 20),
              ] else ...[
                _sectionHeading(
                  'Job requests',
                  'See all',
                  () => setState(() => _selectedTab = 1),
                ),
                const SizedBox(height: 12),
                _emptyJobs(
                  Icons.inbox_outlined,
                  'No new requests',
                  'You passed on the demo request. New customer requests will appear here.',
                ),
                const SizedBox(height: 14),
                _partnerWorkflowTestJobCard(),
                const SizedBox(height: 20),
              ],
              const Text(
                'You’re building trust, one repair at a time.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF718096), fontSize: 13),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFE5EEFF),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.handyman_rounded, color: _blue, size: 26),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning,',
                style: TextStyle(color: Color(0xFF718096), fontSize: 13),
              ),
              SizedBox(height: 2),
              Text(
                'Rahul Sharma',
                style: TextStyle(
                  color: _navy,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: _openNotificationCenter,
          icon: Badge(
            isLabelVisible: _unreadNotificationCount > 0,
            label: Text('$_unreadNotificationCount'),
            child: const Icon(Icons.notifications_none_rounded),
          ),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: _navy,
          ),
        ),
      ],
    );
  }

  Widget _onlineCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _isOnline ? const Color(0xFFEAF8F0) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _isOnline ? const Color(0xFFB7E5C9) : const Color(0xFFE7ECF2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _isOnline
                  ? const Color(0xFFD3F0DE)
                  : const Color(0xFFF0F3F7),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isOnline ? Icons.wifi_tethering : Icons.wifi_off_rounded,
              color: _isOnline
                  ? const Color(0xFF219653)
                  : const Color(0xFF718096),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isOnline ? 'You’re online' : 'You’re offline',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _navy,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _isOnline
                      ? 'You can receive nearby job requests'
                      : 'Go online when you’re ready for jobs',
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _isOnline,
            activeThumbColor: const Color(0xFF219653),
            onChanged: (value) {
              setState(() => _isOnline = value);
              if (value) _notifyPendingDemoJobIfNeeded();
              _scheduleSavedStateWrite();
            },
          ),
        ],
      ),
    );
  }

  Widget _earningsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [_navy, Color(0xFF174A76)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TODAY’S EARNINGS',
                  style: TextStyle(
                    color: Color(0xFFB9D0E5),
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.trending_up_rounded,
                color: Colors.white.withValues(alpha: 0.85),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '₹$_totalTechnicianEarnings',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 34,
            ),
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.work_outline_rounded,
                color: Color(0xFFB9D0E5),
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                '$_completedJobsCount ${_completedJobsCount == 1 ? 'job' : 'jobs'} completed',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              const Spacer(),
              const Text(
                'This week ',
                style: TextStyle(color: Color(0xFFB9D0E5), fontSize: 12),
              ),
              Text(
                '₹$_totalTechnicianEarnings',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, String action, VoidCallback onTap) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(
            action,
            style: const TextStyle(
              color: _blue,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    IconData icon,
    String label,
    String value,
    Color tint,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF718096),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobRequestCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3DA),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'NEW REQUEST',
                  style: TextStyle(
                    color: Color(0xFFB77900),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.near_me_outlined,
                size: 15,
                color: Color(0xFF718096),
              ),
              const SizedBox(width: 4),
              const Text(
                '1.2 km away',
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.electrical_services_rounded,
                  color: _blue,
                  size: 25,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _sampleJobIssueTitle,
                      style: TextStyle(
                        color: _navy,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Electrical repair  ·  Indiranagar',
                      style: TextStyle(color: Color(0xFF718096), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '“$_sampleJobCustomerDescription”',
            style: TextStyle(
              color: Color(0xFF526579),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _passDemoRequest,
                  child: const Text('Pass'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _acceptDemoRequest,
                  style: FilledButton.styleFrom(backgroundColor: _blue),
                  child: const Text('Accept request'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationCenterPage extends StatelessWidget {
  const _NotificationCenterPage({required this.notifications});

  final List<_FixoraNotification> notifications;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        title: const Text(
          'Notifications',
          style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: _navy),
        ),
      ),
      body: notifications.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEAF1FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        color: _blue,
                        size: 31,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'You’re all caught up',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Important updates about new jobs, completed work, and withdrawals will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF718096),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                final (icon, accent, tint) = switch (notification.kind) {
                  'complete' || 'job_completed' => (
                    Icons.task_alt_rounded,
                    const Color(0xFF219653),
                    const Color(0xFFEAF8F0),
                  ),
                  'new_job' => (
                    Icons.work_outline_rounded,
                    const Color(0xFF1769E0),
                    const Color(0xFFEAF1FF),
                  ),
                  'withdrawal' => (
                    Icons.account_balance_wallet_outlined,
                    const Color(0xFFB77900),
                    const Color(0xFFFFF3DA),
                  ),
                  _ => (
                    Icons.receipt_long_outlined,
                    const Color(0xFFB77900),
                    const Color(0xFFFFF3DA),
                  ),
                };
                final time = TimeOfDay.fromDateTime(notification.createdAt)
                    .format(context);
                return Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE7ECF2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(icon, color: accent, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    notification.title,
                                    style: const TextStyle(
                                      color: _navy,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  time,
                                  style: const TextStyle(
                                    color: Color(0xFF718096),
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notification.message,
                              style: const TextStyle(
                                color: Color(0xFF526579),
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class CompletedJobDetailsPage extends StatelessWidget {
  const CompletedJobDetailsPage({
    super.key,
    required this.jobId,
    required this.job,
  });

  final String jobId;
  final CompletedDemoJob job;

  Widget _section({
    required String title,
    required IconData icon,
    required Color tint,
    required Color accent,
    required List<Widget> children,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE3EAF1)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: const TextStyle(
                color: _navy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        if (children.isNotEmpty) ...[const SizedBox(height: 14), ...children],
      ],
    ),
  );

  Widget _infoLine(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF718096), size: 17),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFF526579),
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _moneyLine(
    String label,
    int amount, {
    bool bold = false,
    Color? amountColor,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: bold ? _navy : const Color(0xFF526579),
              fontSize: 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          '₹$amount',
          style: TextStyle(
            color: amountColor ?? _navy,
            fontSize: bold ? 16 : 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _reviewTile({
    required IconData icon,
    required String title,
    required String status,
    required String message,
  }) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F9FC),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFE6ECF2)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFFD99A19), size: 21),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    status,
                    style: const TextStyle(
                      color: Color(0xFF9A6900),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: const TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _photoStrip(String label, List<Uint8List> photos) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: Color(0xFF526579),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 7),
      SizedBox(
        height: 82,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: photos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, index) => ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              photos[index],
              width: 92,
              height: 82,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final hasEvidence =
        job.voiceNotePath?.isNotEmpty == true ||
        job.beforeWorkPhotos.isNotEmpty ||
        job.afterWorkPhotos.isNotEmpty;
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        foregroundColor: _navy,
        title: const Text(
          'Job history',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          _section(
            title: 'Job overview',
            icon: Icons.task_alt_rounded,
            tint: const Color(0xFFEAF8F0),
            accent: const Color(0xFF219653),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'COMPLETED',
                      style: TextStyle(
                        color: Color(0xFF219653),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .4,
                      ),
                    ),
                  ),
                  Text(
                    '#$jobId',
                    style: const TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                job.issueTitle,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              _infoLine(
                Icons.person_outline,
                '${job.customerName} · ${job.serviceArea}',
              ),
              if (job.completedAt != null)
                _infoLine(
                  Icons.event_outlined,
                  'Completed · ${_formatDemoWithdrawalDate(job.completedAt!.toIso8601String())}',
                ),
            ],
          ),
          const SizedBox(height: 12),
          _section(
            title: 'Customer report',
            icon: Icons.chat_bubble_outline_rounded,
            tint: const Color(0xFFEAF1FF),
            accent: _blue,
            children: [
              Text(
                '“${job.customerDescription}”',
                style: const TextStyle(color: _navy, fontSize: 13, height: 1.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _section(
            title: 'Work performed',
            icon: Icons.handyman_outlined,
            tint: const Color(0xFFEAF1FF),
            accent: _blue,
            children: [
              if (job.repairs.isEmpty)
                const Text(
                  'No repair actions were recorded for this job.',
                  style: TextStyle(color: Color(0xFF718096), fontSize: 12),
                )
              else
                for (var i = 0; i < job.repairs.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F9FC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Problem ${i + 1} · ${job.repairs[i].problem}',
                          style: const TextStyle(
                            color: Color(0xFF526579),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          job.repairs[i].diagnosis,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${job.repairs[i].action}${job.repairs[i].quantity > 1 ? ' × ${job.repairs[i].quantity}' : ''}',
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                        if (job.repairs[i].partDescription.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            'Part: ${job.repairs[i].partDescription}',
                            style: const TextStyle(
                              color: Color(0xFF718096),
                              fontSize: 10,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          'Labour ₹${job.repairs[i].serviceCharge} · Parts ₹${job.repairs[i].partsTotal}',
                          style: const TextStyle(
                            color: Color(0xFF526579),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              if (job.completionNote.isNotEmpty) ...[
                const Divider(height: 22),
                const Text(
                  'Technician work note',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  job.completionNote,
                  style: const TextStyle(
                    color: Color(0xFF526579),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
          if (hasEvidence) ...[
            const SizedBox(height: 12),
            _section(
              title: 'Work evidence',
              icon: Icons.perm_media_outlined,
              tint: const Color(0xFFE3F6EA),
              accent: const Color(0xFF168A59),
              children: [
                if (job.voiceNotePath?.isNotEmpty == true)
                  CompletedVoiceNotePlayer(
                    path: job.voiceNotePath!,
                    durationMs: job.voiceNoteDurationMs,
                  ),
                if (job.beforeWorkPhotos.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  _photoStrip('Before repair', job.beforeWorkPhotos),
                ],
                if (job.afterWorkPhotos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _photoStrip('After repair', job.afterWorkPhotos),
                ],
              ],
            ),
          ],
          const SizedBox(height: 12),
          _section(
            title: 'Payment & earnings',
            icon: Icons.account_balance_wallet_outlined,
            tint: const Color(0xFFEAF1FF),
            accent: _blue,
            children: [
              _moneyLine('Service charges', job.serviceCharges),
              _moneyLine('Parts', job.partsTotal),
              _moneyLine('Total job estimate', job.estimateTotal, bold: true),
              const Divider(height: 18),
              _moneyLine(
                'Inspection fee credited earlier',
                job.inspectionFeeCredit,
              ),
              _infoLine(
                Icons.payments_outlined,
                '₹${job.balanceCollected} received by ${job.paymentMethod}',
              ),
              _moneyLine(
                'Illustrative platform fee',
                job.commissionEstimate,
                amountColor: const Color(0xFFB54708),
              ),
              const Divider(height: 18),
              _moneyLine(
                'Technician earnings (estimate)',
                job.technicianNetEstimate,
                bold: true,
                amountColor: const Color(0xFF168A59),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _section(
            title: 'Reviews & ratings',
            icon: Icons.rate_review_outlined,
            tint: const Color(0xFFFFF4DA),
            accent: const Color(0xFFD99A19),
            children: [
              _reviewTile(
                icon: Icons.star_outline_rounded,
                title: 'Customer rating',
                status: 'PENDING',
                message:
                    'No rating has been submitted for this completed job yet.',
              ),
              _reviewTile(
                icon: Icons.rate_review_outlined,
                title: 'Customer review of technician',
                status: 'NOT RECEIVED',
                message: 'Customer feedback will appear here when the review feature is connected.',
              ),
              _reviewTile(
                icon: Icons.engineering_outlined,
                title: 'Technician review of customer',
                status: 'NOT ADDED',
                message:
                    'Your feedback about this customer has not been recorded.',
              ),
              const Text(
                'Review and rating submissions are not connected in this demo yet.',
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class JobDetailsPage extends StatefulWidget {
  const JobDetailsPage({
    super.key,
    required this.initialArrived,
    required this.onArrivalChanged,
    required this.onJobCompleted,
    this.customerPhone = _sampleJobCustomerPhoneNumber,
    this.jobNumber = 'FX-1042',
  });

  final bool initialArrived;
  final ValueChanged<bool> onArrivalChanged;
  final ValueChanged<CompletedDemoJob> onJobCompleted;
  final String? customerPhone;
  final String jobNumber;

  @override
  State<JobDetailsPage> createState() => _JobDetailsPageState();
}

class _JobDetailsPageState extends State<JobDetailsPage> {
  late bool _arrived;
  bool _hasSavedInspectionDraft = false;
  final bool _completed = false;
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<void> _callCustomer() async {
    final phone = widget.customerPhone?.trim();
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This booking does not include a phone number.'),
        ),
      );
      return;
    }

    try {
      final phoneUri = Uri(scheme: 'tel', path: phone);
      final opened = kIsWeb
          ? await launchUrl(phoneUri, webOnlyWindowName: '_blank')
          : await launchUrl(phoneUri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the phone dialer.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone dialer.')),
      );
    }
  }

  Future<void> _openDirections() async {
    const destination = 'Indiranagar, Bengaluru';
    final googleNavigationUri = Uri.parse(
      'google.navigation:q=${Uri.encodeComponent(destination)}',
    );
    final geoUri = Uri.parse('geo:0,0?q=${Uri.encodeComponent(destination)}');
    final webUri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
    });

    var opened = false;
    // Browsers cannot handle native navigation schemes reliably. Open Maps
    // in a separate tab on web, and prefer native handlers on mobile.
    final uris = kIsWeb ? [webUri] : [googleNavigationUri, geoUri, webUri];
    for (final uri in uris) {
      try {
        opened = kIsWeb
            ? await launchUrl(uri, webOnlyWindowName: '_blank')
            : await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (opened) break;
      } catch (_) {
        // Try the next Maps-compatible URL if this device has no handler.
      }
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No Maps app or browser could open directions. Install or enable Google Maps, then try again.',
          ),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _arrived = widget.initialArrived;
    unawaited(_checkSavedInspectionDraft());
  }

  Future<void> _checkSavedInspectionDraft() async {
    try {
      final draft = await _preferences.getString(
        'fixora_inspection_draft_${widget.jobNumber}',
      );
      if (mounted) setState(() => _hasSavedInspectionDraft = draft != null);
    } catch (_) {
      // Keep the normal start action available if local storage cannot be read.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        title: const Text(
          'Job details',
          style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: _navy),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE7ECF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _completed
                            ? const Color(0xFFEAF8F0)
                            : const Color(0xFFEAF1FF),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        _completed
                            ? 'JOB COMPLETE'
                            : _arrived
                            ? 'ARRIVED'
                            : 'ACCEPTED',
                        style: TextStyle(
                          color: _completed ? const Color(0xFF219653) : _blue,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Job #${widget.jobNumber}',
                      style: const TextStyle(
                        color: Color(0xFF718096),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFFEAF1FF),
                      child: Icon(Icons.person, color: _blue),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Mrs. Sharma',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Demo phone  ·  +91 75585 04842',
                            style: const TextStyle(
                              color: Color(0xFF718096),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF3185F4), Color(0xFF0754C8)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _blue.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: IconButton(
                        tooltip: 'Call customer',
                        onPressed: _callCustomer,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 46,
                          height: 46,
                        ),
                        icon: const Icon(
                          Icons.call_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _detailsPanel('Service requested', [
            const _DetailRow(
              icon: Icons.electrical_services_rounded,
              title: _sampleJobIssueTitle,
              subtitle: 'Electrical repair',
            ),
            const SizedBox(height: 14),
            const Text(
              '“$_sampleJobCustomerDescription”',
              style: TextStyle(
                color: Color(0xFF526579),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ]),
          const SizedBox(height: 14),
          _detailsPanel('Location', [
            Container(
              height: 130,
              decoration: BoxDecoration(
                color: const Color(0xFFE6EDF5),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_rounded, color: _blue, size: 31),
                    SizedBox(height: 5),
                    Text(
                      'Indiranagar, Bengaluru',
                      style: TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const _DetailRow(
              icon: Icons.near_me_outlined,
              title: '1.2 km away',
              subtitle: 'Estimated travel time: 8 min',
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _openDirections,
                icon: const Icon(Icons.directions_outlined),
                label: const Text('Open directions'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _blue,
                  side: const BorderSide(color: Color(0xFFBFD4F5)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          _detailsPanel('Next step', [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _completed
                      ? Icons.task_alt_rounded
                      : _arrived
                      ? Icons.check_circle
                      : Icons.info_outline_rounded,
                  color: _arrived ? const Color(0xFF219653) : _blue,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _completed
                        ? 'This job is complete. Return to your jobs; inspection cannot be restarted for this visit.'
                        : _arrived
                        ? 'Arrival recorded. You can now inspect the issue and prepare an estimate.'
                        : 'Travel to the customer and mark your arrival when you reach the address.',
                    style: const TextStyle(
                      color: Color(0xFF526579),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ]),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: _completed
            ? SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text('Back to jobs'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF219653),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              )
            : _arrived
            ? Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: null,
                      style: FilledButton.styleFrom(
                        disabledBackgroundColor: const Color(0xFF219653),
                        disabledForegroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: Text(
                        'Arrived ✓',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => InspectionEstimatePage(
                            customerDescription: _sampleJobCustomerDescription,
                            draftId: widget.jobNumber,
                            onJobCompleted: (job) {
                              widget.onJobCompleted(job);
                              if (mounted) {
                                Navigator.of(context)
                                    .popUntil((route) => route.isFirst);
                              }
                            },
                          ),
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: Text(
                        _hasSavedInspectionDraft
                            ? 'Resume inspection'
                            : 'Start inspection',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              )
            : FilledButton(
                onPressed: () {
                  setState(() => _arrived = true);
                  widget.onArrivalChanged(true);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: const Text(
                  'Mark as arrived',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
      ),
    );
  }

  Widget _detailsPanel(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF718096)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF526579),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF1FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _blue, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFF718096), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EstimateIssue {
  _EstimateIssue({
    required this.id,
    required this.problem,
    required this.diagnosis,
  });

  final int id;
  String problem;
  String diagnosis;
  final Set<String> selectedActionIds = {};
  final Map<String, int> materialOverrides = {};
  final Map<String, int> quantities = {};
}

enum _EstimateStage {
  editing,
  waitingForApproval,
  searchingPartnerShop,
  partnerShopFound,
  approved,
  inProgress,
  workComplete,
  paid,
}

class _PartnerShopPart {
  const _PartnerShopPart({
    required this.name,
    required this.quantity,
    required this.referenceTotal,
    required this.unitPrice,
    required this.isAvailable,
  });

  final String name;
  final int quantity;
  final int referenceTotal;
  final int unitPrice;
  final bool isAvailable;

  int get total => unitPrice * quantity;
}

class _PartnerShopQuote {
  const _PartnerShopQuote({
    required this.id,
    required this.name,
    required this.area,
    required this.distance,
    required this.isOpen,
    required this.parts,
  });

  final String id;
  final String name;
  final String area;
  final String distance;
  final bool isOpen;
  final List<_PartnerShopPart> parts;

  int get total => parts.fold(0, (sum, part) => sum + part.total);
  bool get hasAllParts =>
      parts.isNotEmpty && parts.every((part) => part.isAvailable);
  bool get canSelect => isOpen && hasAllParts;
}

class _PartnerShopComparisonPage extends StatefulWidget {
  const _PartnerShopComparisonPage({
    required this.shops,
    required this.referenceTotal,
  });

  final List<_PartnerShopQuote> shops;
  final int referenceTotal;

  @override
  State<_PartnerShopComparisonPage> createState() =>
      _PartnerShopComparisonPageState();
}

class _PartnerShopComparisonPageState
    extends State<_PartnerShopComparisonPage> {
  _PartnerShopQuote? _selectedShop;

  @override
  void initState() {
    super.initState();
    final selectable = widget.shops.where((shop) => shop.canSelect).toList()
      ..sort((a, b) => a.total.compareTo(b.total));
    _selectedShop = selectable.isEmpty
        ? (widget.shops.isEmpty ? null : widget.shops.first)
        : selectable.first;
  }

  Future<void> _openDirections(_PartnerShopQuote shop) async {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${shop.name}, ${shop.area}, Bengaluru',
    });
    try {
      final opened = await launchUrl(uri, webOnlyWindowName: '_blank');
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open shop directions.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open shop directions.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectable = widget.shops.where((shop) => shop.canSelect).toList();
    final bestPrice = selectable.isEmpty
        ? null
        : selectable.map((shop) => shop.total).reduce((a, b) => a < b ? a : b);
    final selectedShop = _selectedShop;
    final saving = selectedShop == null
        ? 0
        : widget.referenceTotal - selectedShop.total;
    final sortedShops = [...widget.shops]
      ..sort((a, b) => a.total.compareTo(b.total));
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        foregroundColor: _navy,
        title: const Text(
          'Compare partner shops',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF8F0), Color(0xFFF7FCF8)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFD4EEDF)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFD8F3E3),
                  child: Icon(
                    Icons.storefront_rounded,
                    color: Color(0xFF168A59),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.shops.isEmpty
                            ? 'No matching shop listings'
                            : '${widget.shops.length} shop${widget.shops.length == 1 ? '' : 's'} with matching listings',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.shops.fold<int>(0, (count, shop) => count + shop.parts.length)} requested part lines · prices from shop listings',
                        style: const TextStyle(
                          color: Color(0xFF668174),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (sortedShops.isEmpty)
            _emptyPartnerShops()
          else
            for (final shop in sortedShops)
              _shopCard(
                shop,
                isBest:
                    bestPrice != null &&
                    shop.canSelect &&
                    shop.total == bestPrice,
                isSelected: shop.id == selectedShop?.id,
              ),
          if (sortedShops.isNotEmpty) const SizedBox(height: 10),
          const Text(
            'Prices and stock come from registered shop listings. Confirm the order with the shop before collecting parts.',
            style: TextStyle(
              color: Color(0xFF718096),
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selectedShop != null && saving > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Selected quote saves about ₹$saving vs. reference',
                  style: const TextStyle(
                    color: Color(0xFF168A59),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: selectedShop?.canSelect == true
                    ? () => Navigator.of(context).pop(selectedShop)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF168A59),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  selectedShop == null
                      ? 'No shop is ready for this parts list'
                      : selectedShop.canSelect
                      ? 'Choose ${selectedShop.name} · ₹${selectedShop.total}'
                      : selectedShop.isOpen
                      ? 'Some requested parts are not listed'
                      : 'Selected shop is currently closed',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyPartnerShops() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 32),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE2EAF0)),
    ),
    child: const Column(
      children: [
        Icon(Icons.storefront_outlined, size: 38, color: Color(0xFF718096)),
        SizedBox(height: 12),
        Text(
          'No matching parts listed yet',
          style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
        SizedBox(height: 5),
        Text(
          'No registered Hardware shop currently has active stock matching the parts in this estimate. Shops will appear here when they list matching items.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF718096), fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );

  Widget _shopCard(
    _PartnerShopQuote shop, {
    required bool isBest,
    required bool isSelected,
  }) {
    final savingVsReference = shop.hasAllParts
        ? widget.referenceTotal - shop.total
        : 0;
    final border = isSelected
        ? const Color(0xFF168A59)
        : const Color(0xFFE2EAF0);
    return GestureDetector(
      onTap: shop.canSelect ? () => setState(() => _selectedShop = shop) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF1FBF5) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border, width: isSelected ? 2 : 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .035),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFE3F6EA),
                  child: const Icon(
                    Icons.store_mall_directory_rounded,
                    color: Color(0xFF168A59),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop.name,
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${shop.area} · ${shop.distance}',
                        style: const TextStyle(
                          color: Color(0xFF718096),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (isSelected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Color(0xFF168A59),
                        size: 21,
                      ),
                    const SizedBox(height: 3),
                    Text(
                      shop.hasAllParts ? '₹${shop.total}' : '—',
                      style: const TextStyle(
                        color: Color(0xFF168A59),
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'total',
                      style: TextStyle(color: Color(0xFF718096), fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                if (isBest)
                  _shopChip(
                    'LOWEST LISTED PRICE',
                    const Color(0xFFE3F6EA),
                    const Color(0xFF168A59),
                  ),
                if (isSelected)
                  _shopChip(
                    'YOUR PICK',
                    const Color(0xFFE3F6EA),
                    const Color(0xFF168A59),
                  ),
                _shopChip(
                  shop.isOpen ? 'OPEN NOW' : 'CURRENTLY CLOSED',
                  shop.isOpen
                      ? const Color(0xFFE3F6EA)
                      : const Color(0xFFFFF4DA),
                  shop.isOpen
                      ? const Color(0xFF168A59)
                      : const Color(0xFF9A6900),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8FA),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 16,
                    color: Color(0xFF718096),
                  ),
                  SizedBox(width: 7),
                  Text(
                    'ITEMIZED PARTS QUOTE',
                    style: TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .5,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'PRICE',
                    style: TextStyle(
                      color: Color(0xFF718096),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            for (final part in shop.parts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF9AB4A6),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        part.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF526579),
                          fontSize: 11,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '×${part.quantity}',
                      style: const TextStyle(
                        color: Color(0xFF718096),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 88,
                      child: Text(
                        part.isAvailable ? '₹${part.total}' : 'Not listed',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          color: _navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    shop.hasAllParts
                        ? 'Parts total'
                        : 'Available parts subtotal',
                    style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '₹${shop.total}',
                  style: const TextStyle(
                    color: Color(0xFF168A59),
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            if (savingVsReference > 0) ...[
              const SizedBox(height: 4),
              Text(
                'About ₹$savingVsReference below reference price',
                style: const TextStyle(
                  color: Color(0xFF168A59),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _openDirections(shop),
                icon: const Icon(Icons.directions_outlined, size: 18),
                label: const Text('Directions'),
                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shopChip(String label, Color background, Color foreground) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: 9,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

class InspectionEstimatePage extends StatefulWidget {
  const InspectionEstimatePage({
    super.key,
    required this.customerDescription,
    required this.onJobCompleted,
    this.draftId = 'FX-1042',
  });

  final String customerDescription;
  final ValueChanged<CompletedDemoJob> onJobCompleted;
  final String draftId;

  @override
  State<InspectionEstimatePage> createState() => _InspectionEstimatePageState();
}

class _InspectionEstimatePageState extends State<InspectionEstimatePage>
    with WidgetsBindingObserver {
  static const _inspectionCredit = 149;
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  Timer? _draftSaveTimer;
  bool _draftLoaded = false;
  int _nextIssueId = 1;
  late final List<_EstimateIssue> _issues;
  _EstimateStage _stage = _EstimateStage.editing;
  String? _paymentMethod;
  bool _revisionRequested = false;
  Timer? _partnerSearchTimer;
  _PartnerShopQuote? _selectedPartnerShop;
  bool _partnerComparisonOpen = false;
  final AudioRecorder _voiceRecorder = AudioRecorder();
  final AudioPlayer _voicePreviewPlayer = AudioPlayer();
  Timer? _recordingTicker;
  Stopwatch? _recordingStopwatch;
  bool _isRecordingVoiceNote = false;
  bool _isPlayingVoicePreview = false;
  String? _voiceNotePath;
  String? _activeRecordingPath;
  int? _voiceNoteDurationMs;
  final Set<String> _completedActions = {};
  final List<Uint8List> _beforeWorkPhotos = [];
  final List<String> _beforeWorkPhotoPaths = [];
  final List<Uint8List> _afterWorkPhotos = [];
  final List<String> _afterWorkPhotoPaths = [];
  final TextEditingController _completionNoteController =
      TextEditingController();

  bool get _sent => _stage != _EstimateStage.editing;
  bool get _allRepairActionsComplete => _selectedRows.every(
    (row) => _completedActions.contains(_rowKey(row.issue, row.action)),
  );

  int get _completedActionCount => _selectedRows
      .where(
        (row) => _completedActions.contains(_rowKey(row.issue, row.action)),
      )
      .length;

  String _rowKey(_EstimateIssue issue, ElectricalRepairAction action) =>
      '${issue.id}:${action.id}';

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _partnerSearchTimer?.cancel();
    _draftSaveTimer?.cancel();
    if (_draftLoaded) unawaited(_writeDraft());
    _recordingTicker?.cancel();
    _completionNoteController.dispose();
    unawaited(_voiceRecorder.dispose());
    unawaited(_voicePreviewPlayer.dispose());
    super.dispose();
  }

  Future<void> _startVoiceRecording() async {
    try {
      if (!await _voiceRecorder.hasPermission()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Allow microphone access to record a voice note.'),
            ),
          );
        }
        return;
      }
      final path = await voice_note_storage.newVoiceNotePath();
      await _voiceRecorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path ?? '',
      );
      if (!mounted) return;
      _recordingStopwatch = Stopwatch()..start();
      setState(() {
        _activeRecordingPath = path;
        _isRecordingVoiceNote = true;
      });
      _recordingTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not start voice recording. Check microphone access.',
          ),
        ),
      );
    }
  }

  Future<void> _stopVoiceRecording() async {
    if (!_isRecordingVoiceNote) return;
    try {
      final path = await _voiceRecorder.stop();
      _recordingTicker?.cancel();
      _recordingStopwatch?.stop();
      if (!mounted) return;
      setState(() {
        final previousPath = _voiceNotePath;
        _voiceNotePath = path ?? _activeRecordingPath;
        _voiceNoteDurationMs = _recordingStopwatch?.elapsedMilliseconds;
        _activeRecordingPath = null;
        _isRecordingVoiceNote = false;
        if (previousPath != null && previousPath != _voiceNotePath) {
          unawaited(voice_note_storage.deleteVoiceNote(previousPath));
        }
      });
      if (_voiceNotePath == null || _voiceNotePath!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The recording could not be saved on this device.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isRecordingVoiceNote = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not finish the voice recording.')),
      );
    }
  }

  Future<void> _toggleVoicePreview() async {
    final path = _voiceNotePath;
    if (path == null || path.isEmpty) return;
    try {
      if (_isPlayingVoicePreview) {
        await _voicePreviewPlayer.pause();
      } else {
        await _voicePreviewPlayer.play(
          kIsWeb ? UrlSource(path) : DeviceFileSource(path),
        );
        if (mounted) setState(() => _isPlayingVoicePreview = true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play this voice note.')),
        );
      }
    }
  }

  Widget _voiceNoteControls() {
    final elapsed = _recordingStopwatch?.elapsed ?? Duration.zero;
    final label =
        '${elapsed.inMinutes}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FBF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4EEDF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mic_none_rounded, color: Color(0xFF168A59)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Voice note',
                  style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
                ),
              ),
              if (_voiceNotePath?.isNotEmpty == true)
                IconButton(
                  tooltip: _isPlayingVoicePreview
                      ? 'Pause recording'
                      : 'Play recording',
                  onPressed: _toggleVoicePreview,
                  icon: Icon(
                    _isPlayingVoicePreview
                        ? Icons.pause_circle
                        : Icons.play_circle,
                    color: const Color(0xFF168A59),
                  ),
                ),
              if (_voiceNotePath?.isNotEmpty == true)
                IconButton(
                  tooltip: 'Delete recording',
                  onPressed: () {
                    final oldPath = _voiceNotePath;
                    setState(() {
                      _voiceNotePath = null;
                      _voiceNoteDurationMs = null;
                      _isPlayingVoicePreview = false;
                    });
                    if (oldPath != null) {
                      unawaited(voice_note_storage.deleteVoiceNote(oldPath));
                    }
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFF718096),
                  ),
                ),
              FilledButton.icon(
                onPressed: _isRecordingVoiceNote
                    ? _stopVoiceRecording
                    : _startVoiceRecording,
                style: FilledButton.styleFrom(
                  backgroundColor: _isRecordingVoiceNote
                      ? const Color(0xFFB42318)
                      : const Color(0xFF168A59),
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                icon: Icon(
                  _isRecordingVoiceNote
                      ? Icons.stop_rounded
                      : Icons.mic_rounded,
                  size: 18,
                ),
                label: Text(_isRecordingVoiceNote ? 'Stop $label' : 'Record'),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            _isRecordingVoiceNote
                ? 'Recording… describe what you repaired in your own language.'
                : _voiceNotePath?.isNotEmpty == true
                ? 'Saved with this job · ${((_voiceNoteDurationMs ?? 0) / 1000).round()} sec'
                : kIsWeb
                ? 'Record a spoken work summary. It remains available in completed history for this browser session.'
                : 'Record a spoken work summary. It will be saved with the job and available in completed history.',
            style: const TextStyle(
              color: Color(0xFF668174),
              fontSize: 10,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  bool get _hasPartsToSource =>
      _selectedRows.any((row) => _partAmount(row.issue, row.action) > 0);

  void _beginPartnerShopSearch() {
    _partnerSearchTimer?.cancel();
    if (!_hasPartsToSource) {
      setState(() => _stage = _EstimateStage.approved);
      return;
    }
    setState(() => _stage = _EstimateStage.searchingPartnerShop);
    _partnerSearchTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted || _stage != _EstimateStage.searchingPartnerShop) return;
      unawaited(_openPartnerShopComparison());
    });
  }

  Future<List<_PartnerShopQuote>> _partnerShopQuotes() async {
    final registeredShops = await FixoraTechnicianCloud.loadRegisteredShops();
    final requestedParts = _selectedRows
        .where((row) => _partAmount(row.issue, row.action) > 0)
        .map(
          (row) => (
            name: row.action.partLabel.isEmpty
                ? row.action.name
                : row.action.partLabel,
            quantity: _quantityFor(row.issue, row.action),
            referenceTotal:
                _partAmount(row.issue, row.action) *
                _quantityFor(row.issue, row.action),
          ),
        )
        .toList();
    String normalized(String value) =>
        value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
    const ignoredWords = {
      'replace',
      'one',
      'matching',
      'the',
      'a',
      'and',
      'with',
      'correctly',
      'rated',
      'approved',
      'up',
      'to',
      'per',
      'sq',
      'mm',
      'internal',
      'damaged',
    };
    final quotes = registeredShops.map((shop) {
      final parts = requestedParts.map((requested) {
        final wantedWords = normalized(requested.name)
            .split(' ')
            .where((word) => word.length > 1 && !ignoredWords.contains(word))
            .toSet();
        Map<String, dynamic>? bestListing;
        var bestScore = 0;
        for (final listing in shop.listings) {
          final listingName = normalized(
            '${listing['name'] ?? ''} ${listing['brand'] ?? ''}',
          );
          final listedWords = listingName.split(' ').toSet();
          final score = wantedWords.intersection(listedWords).length;
          final active = listing['active'] as bool? ?? true;
          final stock = (listing['stock'] as num?)?.toInt() ?? 0;
          if (active && stock >= requested.quantity && score > bestScore) {
            bestListing = listing;
            bestScore = score;
          }
        }
        final enoughMatch =
            wantedWords.isNotEmpty &&
            bestScore >=
                (wantedWords.length == 1 ? 1 : (wantedWords.length / 2).ceil());
        final price = enoughMatch
            ? (bestListing?['price'] as num?)?.toInt() ?? 0
            : 0;
        return _PartnerShopPart(
          name: requested.name,
          quantity: requested.quantity,
          referenceTotal: requested.referenceTotal,
          unitPrice: price,
          isAvailable: enoughMatch && price > 0,
        );
      }).toList();
      final address = shop.address.trim();
      return _PartnerShopQuote(
        id: shop.id,
        name: shop.name,
        area: shop.locationLabel.isEmpty
            ? 'Registered partner'
            : shop.locationLabel,
        distance: address.isEmpty ? 'Address not provided' : address,
        isOpen: shop.isOpen,
        parts: parts,
      );
    }).toList();
    // A shop profile with no matching active stock is not a usable quote.
    // Hide legacy/empty registrations instead of presenting them as a zero
    // price offer in the technician's parts comparison.
    return quotes
        .where((shop) => shop.parts.any((part) => part.isAvailable))
        .toList();
  }

  Future<void> _openPartnerShopComparison() async {
    if (!mounted || _partnerComparisonOpen) return;
    _partnerComparisonOpen = true;
    try {
      final shops = await _partnerShopQuotes();
      if (!mounted) return;
      setState(() => _stage = _EstimateStage.partnerShopFound);
      final selected = await Navigator.of(context).push<_PartnerShopQuote>(
        MaterialPageRoute(
          builder: (_) => _PartnerShopComparisonPage(
            shops: shops,
            referenceTotal: _partsTotal,
          ),
        ),
      );
      if (!mounted || selected == null) return;
      setState(() => _selectedPartnerShop = selected);
    } catch (_) {
      if (mounted) {
        setState(() => _stage = _EstimateStage.approved);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not load registered shops. Check your internet connection and try again.',
            ),
          ),
        );
      }
    } finally {
      _partnerComparisonOpen = false;
    }
  }

  void _confirmPartnerPartsPurchased() {
    setState(() => _stage = _EstimateStage.approved);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Parts purchase recorded for this demo job.'),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final matchedProblem = _matchCustomerDescription(
      widget.customerDescription,
    );
    _issues = [
      _EstimateIssue(id: 0, problem: matchedProblem?.name ?? '', diagnosis: ''),
    ];
    unawaited(_restoreDraft());
  }

  String get _draftKey => 'fixora_inspection_draft_${widget.draftId}';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _draftSaveTimer?.cancel();
      if (_draftLoaded) unawaited(_writeDraft());
    }
  }

  Future<void> _restoreDraft() async {
    try {
      final raw = await _preferences.getString(_draftKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final restoredIssues = <_EstimateIssue>[];
      for (final rawIssue in data['issues'] as List<dynamic>? ?? []) {
        if (rawIssue is! Map<String, dynamic>) continue;
        Map<String, int> intMap(Object? value) {
          if (value is! Map) return {};
          return value.map(
            (key, amount) =>
                MapEntry(key.toString(), amount is num ? amount.toInt() : 1),
          );
        }

        final issue = _EstimateIssue(
          id: (rawIssue['id'] as num?)?.toInt() ?? restoredIssues.length,
          problem: rawIssue['problem'] as String? ?? '',
          diagnosis: rawIssue['diagnosis'] as String? ?? '',
        );
        issue.selectedActionIds.addAll(
          (rawIssue['selectedActionIds'] as List<dynamic>? ?? [])
              .whereType<String>(),
        );
        issue.materialOverrides.addAll(intMap(rawIssue['materialOverrides']));
        issue.quantities.addAll(intMap(rawIssue['quantities']));
        restoredIssues.add(issue);
      }

      final stageName = data['stage'] as String?;
      var restoredStage = _EstimateStage.editing;
      for (final stage in _EstimateStage.values) {
        if (stage.name == stageName) restoredStage = stage;
      }
      // A search animation cannot resume after the process is killed. Return
      // to the partner result step so the user can reopen the comparison.
      if (restoredStage == _EstimateStage.searchingPartnerShop) {
        restoredStage = _EstimateStage.partnerShopFound;
      }
      if (restoredStage == _EstimateStage.paid) {
        await _preferences.remove(_draftKey);
        return;
      }

      final beforePaths = (data['beforeWorkPhotoPaths'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList();
      final afterPaths = (data['afterWorkPhotoPaths'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList();
      final loadedBeforePaths = <String>[];
      final loadedBeforePhotos = <Uint8List>[];
      for (final path in beforePaths) {
        final photo = await photo_storage.loadPhoto(path);
        if (photo != null) {
          loadedBeforePaths.add(path);
          loadedBeforePhotos.add(photo);
        }
      }
      final loadedAfterPaths = <String>[];
      final loadedAfterPhotos = <Uint8List>[];
      for (final path in afterPaths) {
        final photo = await photo_storage.loadPhoto(path);
        if (photo != null) {
          loadedAfterPaths.add(path);
          loadedAfterPhotos.add(photo);
        }
      }
      if (!mounted) return;
      setState(() {
        if (restoredIssues.isNotEmpty) {
          _issues
            ..clear()
            ..addAll(restoredIssues);
          _nextIssueId =
              restoredIssues
                  .map((issue) => issue.id)
                  .reduce((a, b) => a > b ? a : b) +
              1;
        }
        _stage = restoredStage;
        _revisionRequested = data['revisionRequested'] as bool? ?? false;
        _completedActions.addAll(
          (data['completedActions'] as List<dynamic>? ?? [])
              .whereType<String>(),
        );
        _completionNoteController.text =
            data['completionNote'] as String? ?? '';
        _voiceNotePath = data['voiceNotePath'] as String?;
        _voiceNoteDurationMs = (data['voiceNoteDurationMs'] as num?)?.toInt();
        _beforeWorkPhotoPaths.addAll(loadedBeforePaths);
        _beforeWorkPhotos.addAll(loadedBeforePhotos);
        _afterWorkPhotoPaths.addAll(loadedAfterPaths);
        _afterWorkPhotos.addAll(loadedAfterPhotos);
      });
      final selectedShopId = data['selectedPartnerShopId'] as String?;
      if (selectedShopId != null) {
        try {
          final shops = await _partnerShopQuotes();
          final selected = shops.where((shop) => shop.id == selectedShopId);
          if (mounted && selected.isNotEmpty) {
            setState(() => _selectedPartnerShop = selected.first);
          }
        } catch (_) {
          // Keep the saved draft usable if the shops cannot be reached offline.
        }
      }
    } catch (_) {
      // If an old or incomplete draft cannot be read, keep the live form usable.
    } finally {
      _draftLoaded = true;
      if (mounted) setState(() {});
    }
  }

  void _scheduleDraftSave() {
    if (!_draftLoaded) return;
    _draftSaveTimer?.cancel();
    _draftSaveTimer = Timer(const Duration(milliseconds: 250), () {
      unawaited(_writeDraft());
    });
  }

  Future<void> _writeDraft() async {
    if (_stage == _EstimateStage.paid) {
      try {
        await _preferences.remove(_draftKey);
      } catch (_) {}
      return;
    }
    final draft = <String, Object?>{
      'stage': _stage.name,
      'revisionRequested': _revisionRequested,
      'issues': [
        for (final issue in _issues)
          {
            'id': issue.id,
            'problem': issue.problem,
            'diagnosis': issue.diagnosis,
            'selectedActionIds': issue.selectedActionIds.toList(),
            'materialOverrides': issue.materialOverrides,
            'quantities': issue.quantities,
          },
      ],
      'completedActions': _completedActions.toList(),
      'completionNote': _completionNoteController.text,
      'selectedPartnerShopId': _selectedPartnerShop?.id,
      'voiceNotePath': _voiceNotePath,
      'voiceNoteDurationMs': _voiceNoteDurationMs,
      'beforeWorkPhotoPaths': _beforeWorkPhotoPaths,
      'afterWorkPhotoPaths': _afterWorkPhotoPaths,
    };
    try {
      await _preferences.setString(_draftKey, jsonEncode(draft));
    } catch (_) {
      // The active job can continue even if local draft storage is unavailable.
    }
  }

  ElectricalProblem? _matchCustomerDescription(String description) {
    final text = description.toLowerCase();
    bool hasAny(List<String> words) => words.any(text.contains);
    ElectricalProblem named(String prefix) => fixoraElectricalProblems
        .firstWhere((problem) => problem.name.startsWith(prefix));

    if (hasAny(['main board', 'distribution board', 'electrical panel'])) {
      return named('Main electrical board');
    }
    if (hasAny(['mcb', 'breaker', 'keeps tripping', 'trips repeatedly'])) {
      return named('MCB trips');
    }
    if (hasAny(['socket', 'outlet', 'plug point'])) {
      return named('Socket not working');
    }
    if (hasAny(['fan', 'ceiling fan'])) return named('Fan is not starting');
    if (hasAny(['doorbell', 'bell does not', 'bell not ringing'])) {
      return named('Doorbell does not ring');
    }
    if (hasAny(['light', 'bulb', 'tube light', 'flicker'])) {
      return named('Light flickers');
    }
    if (hasAny(['shock', 'exposed wire', 'burning smell', 'burnt wire'])) {
      return named('Burning smell');
    }
    if (hasAny(['no power', 'power out', 'room has no electricity'])) {
      return named('No power in one room');
    }
    if (hasAny(['switch', 'switchboard', 'main switch'])) {
      return named('Switchboard / switch');
    }
    return null;
  }

  ElectricalProblem? _problemFor(_EstimateIssue issue) {
    for (final problem in fixoraElectricalProblems) {
      if (problem.name == issue.problem) return problem;
    }
    return null;
  }

  ElectricalDiagnosis? _diagnosisFor(_EstimateIssue issue) {
    final problem = _problemFor(issue);
    if (problem == null) return null;
    for (final diagnosis in problem.diagnoses) {
      if (diagnosis.name == issue.diagnosis) return diagnosis;
    }
    return null;
  }

  List<ElectricalRepairAction> _selectedActionsFor(_EstimateIssue issue) =>
      (_diagnosisFor(issue)?.actions ?? const <ElectricalRepairAction>[])
          .where((action) => issue.selectedActionIds.contains(action.id))
          .toList();

  int _partAmount(_EstimateIssue issue, ElectricalRepairAction action) =>
      issue.materialOverrides[action.id] ?? action.partPrice ?? 0;

  int _quantityFor(_EstimateIssue issue, ElectricalRepairAction action) =>
      issue.quantities[action.id] ?? 1;

  List<({_EstimateIssue issue, ElectricalRepairAction action})>
  get _selectedRows => [
    for (final issue in _issues)
      for (final action in _selectedActionsFor(issue))
        (issue: issue, action: action),
  ];

  bool get _hasUnpricedParts => _selectedRows.any(
    (row) =>
        row.action.partPrice == null &&
        !row.issue.materialOverrides.containsKey(row.action.id),
  );

  int get _laborTotal => _selectedRows.fold(
    0,
    (sum, row) =>
        sum + row.action.serviceCharge * _quantityFor(row.issue, row.action),
  );
  int get _partsTotal => _selectedRows.fold(
    0,
    (sum, row) =>
        sum +
        _partAmount(row.issue, row.action) *
            _quantityFor(row.issue, row.action),
  );
  int get _subtotal => _laborTotal + _partsTotal;
  int get _balance => (_subtotal - _inspectionCredit).clamp(0, 1 << 30).toInt();

  @override
  Widget build(BuildContext context) {
    if (_draftLoaded) _scheduleDraftSave();
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        title: const Text(
          'Inspection & estimate',
          style: TextStyle(color: _navy, fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: _navy),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _progressTrack(),
          const SizedBox(height: 14),
          if (_sent || _revisionRequested) ...[
            _workflowStatusCard(),
            const SizedBox(height: 14),
          ],
          if (_stage == _EstimateStage.searchingPartnerShop ||
              _stage == _EstimateStage.partnerShopFound ||
              (_stage == _EstimateStage.approved && _hasPartsToSource)) ...[
            _partnerShopStepCard(),
            const SizedBox(height: 14),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: _blue),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Customer wrote',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '“${widget.customerDescription}”',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Add each problem you found, choose its diagnosis, then select the relevant repairs. Service prices are Bengaluru listing benchmarks; confirm the exact part and measured quantity before sending.',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_stage == _EstimateStage.inProgress) ...[
            _repairChecklistCard(),
            const SizedBox(height: 14),
          ],
          ...List.generate(
            _issues.length,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _issueCard(index, _issues[index]),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _sent
                ? null
                : () => setState(() {
                    _issues.add(
                      _EstimateIssue(
                        id: _nextIssueId++,
                        problem: '',
                        diagnosis: '',
                      ),
                    );
                  }),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add another problem'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _blue,
              padding: const EdgeInsets.symmetric(vertical: 13),
              side: const BorderSide(color: Color(0xFFB8CCEB)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_hasPartsToSource) ...[
            _hardwarePartnerCatalogCard(),
            const SizedBox(height: 14),
          ],
          _estimateSummary(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: _stageActionFooter(),
      ),
    );
  }

  Widget _hardwarePartnerCatalogCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFE8F7EF), Color(0xFFF7FBF8)],
      ),
      border: Border.all(color: const Color(0xFFCBEBD8)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(
          backgroundColor: Color(0xFFD6F2E1),
          child: Icon(Icons.storefront_rounded, color: Color(0xFF14865B)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fixora Hardware Partner',
                style: TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Shop product listings and live prices will appear here when the two apps are connected.',
                style: TextStyle(
                  color: Color(0xFF668174),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF2D7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'APP CONNECTION · NEXT STEP',
                  style: TextStyle(
                    color: Color(0xFF9B6200),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _stageActionFooter() {
    if (_stage == _EstimateStage.paid) return const SizedBox.shrink();

    late final String label;
    late final VoidCallback? action;
    late final Color color;
    late final IconData icon;
    switch (_stage) {
      case _EstimateStage.editing:
        label = _selectedRows.isEmpty
            ? 'Select a repair action'
            : _hasUnpricedParts
            ? 'Enter actual part price'
            : _revisionRequested
            ? 'Send revised estimate'
            : 'Send estimate for approval';
        action = _selectedRows.isEmpty || _hasUnpricedParts
            ? null
            : () => setState(() {
                _revisionRequested = false;
                _stage = _EstimateStage.waitingForApproval;
              });
        color = _blue;
        icon = Icons.send_rounded;
      case _EstimateStage.waitingForApproval:
        label = 'Simulate customer approval · demo';
        action = _beginPartnerShopSearch;
        color = const Color(0xFF168A59);
        icon = Icons.verified_rounded;
      case _EstimateStage.searchingPartnerShop:
        label = 'Searching partner shops…';
        action = null;
        color = const Color(0xFF168A59);
        icon = Icons.travel_explore_rounded;
      case _EstimateStage.partnerShopFound:
        label = _selectedPartnerShop == null
            ? 'Compare registered shop listings'
            : 'Confirm parts purchased';
        action = _selectedPartnerShop == null
            ? _openPartnerShopComparison
            : _confirmPartnerPartsPurchased;
        color = const Color(0xFF168A59);
        icon = _selectedPartnerShop == null
            ? Icons.compare_arrows_rounded
            : Icons.shopping_bag_outlined;
      case _EstimateStage.approved:
        label = 'Start repair';
        action = () => setState(() => _stage = _EstimateStage.inProgress);
        color = _blue;
        icon = Icons.build_rounded;
      case _EstimateStage.inProgress:
        label = _allRepairActionsComplete
            ? 'Mark repair complete'
            : 'Complete checklist to continue';
        action = _allRepairActionsComplete
            ? () => setState(() => _stage = _EstimateStage.workComplete)
            : null;
        color = const Color(0xFF168A59);
        icon = Icons.task_alt_rounded;
      case _EstimateStage.workComplete:
        label = 'Record payment received · ₹$_balance';
        action = _choosePaymentMethod;
        color = const Color(0xFF168A59);
        icon = Icons.payments_rounded;
      case _EstimateStage.paid:
        return const SizedBox.shrink();
    }

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: action,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: const Color(0xFFB7C4D3),
          disabledForegroundColor: Colors.white,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }

  Widget _progressTrack() {
    const labels = [
      'Inspect',
      'Estimate',
      'Approval',
      'Parts',
      'Repair',
      'Payment',
    ];
    final current = switch (_stage) {
      _EstimateStage.editing => _revisionRequested ? 1 : 0,
      _EstimateStage.waitingForApproval => 2,
      _EstimateStage.searchingPartnerShop => 3,
      _EstimateStage.partnerShopFound => 3,
      _EstimateStage.approved => _hasPartsToSource ? 4 : 3,
      _EstimateStage.inProgress => _hasPartsToSource ? 4 : 3,
      _EstimateStage.workComplete => 5,
      _EstimateStage.paid => 5,
    };
    final currentColor = switch (_stage) {
      _EstimateStage.waitingForApproval ||
      _EstimateStage.searchingPartnerShop ||
      _EstimateStage.workComplete => const Color(0xFFB77900),
      _EstimateStage.partnerShopFound ||
      _EstimateStage.approved ||
      _EstimateStage.inProgress ||
      _EstimateStage.paid => const Color(0xFF219653),
      _ => _blue,
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 13, 10, 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            Expanded(
              flex: 3,
              child: Column(
                children: [
                  Container(
                    width: 25,
                    height: 25,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _stage == _EstimateStage.paid || index < current
                          ? const Color(0xFF219653)
                          : index == current
                          ? currentColor
                          : const Color(0xFFE8EDF4),
                    ),
                    child: _stage == _EstimateStage.paid || index < current
                        ? const Icon(Icons.check, color: Colors.white, size: 15)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: index == current
                                  ? Colors.white
                                  : const Color(0xFF718096),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      color: index == current ? _navy : const Color(0xFF718096),
                      fontSize: 9,
                      fontWeight: index == current
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (index < labels.length - 1)
              Expanded(
                flex: 1,
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 15),
                  color: index < current
                      ? const Color(0xFF219653)
                      : const Color(0xFFE8EDF4),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _repairChecklistCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Approved repair checklist',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Mark each approved action when it is finished ($_completedActionCount/${_selectedRows.length}).',
            style: const TextStyle(color: Color(0xFF718096), fontSize: 11),
          ),
          const SizedBox(height: 7),
          for (final row in _selectedRows)
            Material(
              color: Colors.white,
              child: CheckboxListTile(
                value: _completedActions.contains(
                  _rowKey(row.issue, row.action),
                ),
                onChanged: (done) => setState(() {
                  final key = _rowKey(row.issue, row.action);
                  if (done == true) {
                    _completedActions.add(key);
                  } else {
                    _completedActions.remove(key);
                  }
                }),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: const Color(0xFF219653),
                title: Text(
                  row.action.name,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  row.issue.problem,
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 10,
                  ),
                ),
                dense: true,
              ),
            ),
          const Divider(height: 20),
          const Text(
            'Completion note',
            style: TextStyle(
              color: _navy,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _completionNoteController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Describe the work completed or anything the customer should know',
              filled: true,
              fillColor: const Color(0xFFF9FBFD),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _voiceNoteControls(),
          const SizedBox(height: 12),
          _workEvidenceSection(before: true),
          const SizedBox(height: 12),
          _workEvidenceSection(before: false),
          const SizedBox(height: 6),
          Text(
            kIsWeb
                ? 'Photos remain in this browser session. They are not uploaded.'
                : 'Photos are saved on this device only; they are not uploaded.',
            style: const TextStyle(color: Color(0xFF718096), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _workEvidenceSection({required bool before}) {
    final photos = before ? _beforeWorkPhotos : _afterWorkPhotos;
    final label = before ? 'Before repair' : 'After repair';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$label photos (${photos.length}/4)',
                style: const TextStyle(
                  color: _navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: photos.length >= 4
                  ? null
                  : () => _addWorkEvidence(before: before),
              icon: const Icon(Icons.add_a_photo_outlined, size: 16),
              label: const Text('Add photo'),
            ),
          ],
        ),
        if (photos.isEmpty)
          Text(
            'Optional · keep a photo record of the $label state.',
            style: const TextStyle(color: Color(0xFF718096), fontSize: 10),
          )
        else
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(
                      photos[index],
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: IconButton.filledTonal(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Remove photo',
                      onPressed: () =>
                          _removeWorkEvidence(before: before, index: index),
                      icon: const Icon(Icons.close, size: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _addWorkEvidence({required bool before}) async {
    final photos = before ? _beforeWorkPhotos : _afterWorkPhotos;
    final paths = before ? _beforeWorkPhotoPaths : _afterWorkPhotoPaths;
    final remaining = 4 - photos.length;
    try {
      final selected = await ImagePicker().pickMultiImage(
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
        limit: remaining,
      );
      if (!mounted || selected.isEmpty) return;
      final addedPhotos = <Uint8List>[];
      final addedPaths = <String>[];
      for (final file in selected.take(remaining)) {
        final bytes = await file.readAsBytes();
        final path = await photo_storage.savePhoto(
          bytes,
          before ? 'job_before' : 'job_after',
        );
        addedPhotos.add(bytes);
        addedPaths.add(path ?? '');
      }
      if (!mounted) return;
      setState(() {
        photos.addAll(addedPhotos);
        paths.addAll(addedPaths);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not add the job photos. Try again.'),
        ),
      );
    }
  }

  Future<void> _removeWorkEvidence({
    required bool before,
    required int index,
  }) async {
    final photos = before ? _beforeWorkPhotos : _afterWorkPhotos;
    final paths = before ? _beforeWorkPhotoPaths : _afterWorkPhotoPaths;
    if (index < 0 || index >= photos.length) return;
    final path = index < paths.length ? paths[index] : '';
    if (path.isNotEmpty) await photo_storage.deletePhoto(path);
    if (!mounted) return;
    setState(() {
      photos.removeAt(index);
      if (index < paths.length) paths.removeAt(index);
    });
  }

  Widget _partnerShopStepCard() {
    if (_stage == _EstimateStage.searchingPartnerShop) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FBF5),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFCDE8D8)),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Color(0xFF168A59),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Searching for nearby partner shops…',
                style: TextStyle(
                  color: Color(0xFF174632),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final selectedShop = _selectedPartnerShop;
    final purchased = _stage == _EstimateStage.approved;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF0FBF5), Color(0xFFE4F6EC)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCDE8D8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_rounded, color: Color(0xFF168A59)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  selectedShop == null
                      ? 'Compare nearby partner shops'
                      : selectedShop.name,
                  style: const TextStyle(
                    color: Color(0xFF174632),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (selectedShop != null)
                Text(
                  '₹${selectedShop.total}',
                  style: const TextStyle(
                    color: Color(0xFF168A59),
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            selectedShop == null
                ? 'Open a separate page to compare registered shops and their listed prices.'
                : '${selectedShop.area} · ${selectedShop.isOpen ? 'Open now' : 'Currently closed'}',
            style: const TextStyle(
              color: Color(0xFF668174),
              fontSize: 11,
              height: 1.35,
            ),
          ),
          if (selectedShop != null) ...[
            const SizedBox(height: 10),
            for (final part in selectedShop.parts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${part.name} × ${part.quantity}',
                        style: const TextStyle(
                          color: Color(0xFF365746),
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Text(
                      part.isAvailable
                          ? '₹${part.total}'
                          : 'Not listed / out of stock',
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 6),
          const Text(
            'Prices and stock reflect the latest shop listing. Confirm parts with the shop before collecting.',
            style: TextStyle(
              color: Color(0xFF668174),
              fontSize: 10,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 9),
          if (selectedShop != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _openPartnerShopDirections,
                  icon: const Icon(Icons.directions_rounded),
                  label: const Text('Directions'),
                ),
                if (purchased)
                  const Chip(
                    avatar: Icon(
                      Icons.check_circle,
                      color: Color(0xFF168A59),
                      size: 18,
                    ),
                    label: Text('Purchase recorded'),
                  ),
                if (!purchased)
                  TextButton(
                    onPressed: _openPartnerShopComparison,
                    child: const Text('Change shop'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openPartnerShopDirections() async {
    final shop = _selectedPartnerShop;
    if (shop == null) return;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${shop.name}, ${shop.distance}, Bengaluru',
    });
    try {
      final opened = await launchUrl(uri, webOnlyWindowName: '_blank');
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open shop directions.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open shop directions.')),
      );
    }
  }

  Widget _workflowStatusCard() {
    late final String title;
    late final String badge;
    late final String message;
    late final IconData icon;
    late final Color tint;
    late final Color accent;
    late final String? actionLabel;
    late final VoidCallback? action;
    String? secondaryLabel;
    VoidCallback? secondaryAction;

    switch (_stage) {
      case _EstimateStage.editing:
        if (!_revisionRequested) return const SizedBox.shrink();
        title = 'Customer requested a change';
        badge = 'CHANGES REQUESTED';
        message = 'Review the estimate below, make the requested changes, then send it again.';
        icon = Icons.edit_note_rounded;
        tint = const Color(0xFFFFF3DA);
        accent = const Color(0xFFB77900);
        actionLabel = null;
        action = null;
      case _EstimateStage.waitingForApproval:
        title = 'Estimate sent';
        badge = 'AWAITING APPROVAL';
        message = 'Waiting for the customer to approve the work and price.';
        icon = Icons.schedule_rounded;
        tint = const Color(0xFFFFF3DA);
        accent = const Color(0xFFB77900);
        actionLabel = 'Simulate customer approval (demo)';
        action = _beginPartnerShopSearch;
        secondaryLabel = 'Demo: customer requests a change';
        secondaryAction = () => setState(() {
          _partnerSearchTimer?.cancel();
          _stage = _EstimateStage.editing;
          _revisionRequested = true;
        });
      case _EstimateStage.searchingPartnerShop:
        title = 'Finding a partner shop';
        badge = 'SEARCHING';
        message = 'Matching the customer-approved parts with a nearby shop.';
        icon = Icons.travel_explore_rounded;
        tint = const Color(0xFFE3F6EA);
        accent = const Color(0xFF168A59);
        actionLabel = null;
        action = null;
      case _EstimateStage.partnerShopFound:
        title = 'Compare partner shops';
        badge = 'PARTS TO PURCHASE';
        message = _selectedPartnerShop == null
            ? 'Compare registered Hardware shops and review their listed prices and stock before purchasing parts.'
            : 'Selected ${_selectedPartnerShop!.name}. Review the quote below, then confirm the purchase.';
        icon = Icons.storefront_rounded;
        tint = const Color(0xFFE3F6EA);
        accent = const Color(0xFF168A59);
        actionLabel = _selectedPartnerShop == null
            ? 'Compare registered shop listings'
            : 'Change selected shop';
        action = _openPartnerShopComparison;
      case _EstimateStage.approved:
        title = _hasPartsToSource ? 'Parts purchased' : 'Customer approved';
        badge = _hasPartsToSource ? 'READY TO REPAIR' : 'APPROVED';
        message = _hasPartsToSource
            ? 'Parts purchase recorded. You can now begin the approved repair.'
            : 'No parts are needed for this repair. You can begin the approved work.';
        icon = _hasPartsToSource
            ? Icons.task_alt_rounded
            : Icons.verified_outlined;
        tint = const Color(0xFFEAF8F0);
        accent = const Color(0xFF219653);
        actionLabel = 'Start repair';
        action = () => setState(() => _stage = _EstimateStage.inProgress);
      case _EstimateStage.inProgress:
        title = 'Repair in progress';
        badge = 'IN PROGRESS';
        message = _allRepairActionsComplete
            ? 'All checklist items are marked done. Review your note, then finish the repair.'
            : 'Complete the approved repair checklist below. You can mark the job complete after every item is done.';
        icon = Icons.handyman_outlined;
        tint = const Color(0xFFEAF1FF);
        accent = _blue;
        actionLabel = _allRepairActionsComplete
            ? 'Mark repair complete'
            : 'Complete checklist to continue';
        action = _allRepairActionsComplete
            ? () => setState(() => _stage = _EstimateStage.workComplete)
            : null;
      case _EstimateStage.workComplete:
        title = 'Repair marked complete';
        badge = 'REPAIR COMPLETE';
        message =
            'Balance due: ₹$_balance. Record payment only after you receive it.';
        icon = Icons.task_alt_rounded;
        tint = const Color(0xFFEAF8F0);
        accent = const Color(0xFF219653);
        actionLabel = 'Record payment received';
        action = _choosePaymentMethod;
      case _EstimateStage.paid:
        title = 'Job complete';
        badge = 'JOB COMPLETE';
        message =
            '₹$_balance received by ${_paymentMethod ?? 'customer payment'}. This is recorded on this device only.';
        icon = Icons.check_circle_rounded;
        tint = const Color(0xFFEAF8F0);
        accent = const Color(0xFF219653);
        actionLabel = null;
        action = null;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              _statusBadge(badge, tint, accent),
              if (_stage == _EstimateStage.workComplete)
                _statusBadge(
                  'PAYMENT PENDING',
                  const Color(0xFFFFF3DA),
                  const Color(0xFFB77900),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                child: Icon(icon, color: accent, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Color(0xFF526579),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actionLabel != null && action != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: tint.withValues(alpha: .65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.arrow_forward_rounded, size: 15, color: accent),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'NEXT · $actionLabel',
                      style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.push_pin_rounded,
                    size: 14,
                    color: Color(0xFF718096),
                  ),
                ],
              ),
            ),
          ],
          if (secondaryLabel != null)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: secondaryAction,
                child: Text(secondaryLabel),
              ),
            ),
          if (_stage == _EstimateStage.waitingForApproval)
            const Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text(
                'Demo control only. In the live app, approval will arrive from the customer app.',
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusBadge(String label, Color tint, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.35,
        ),
      ),
    );
  }

  Future<void> _choosePaymentMethod() async {
    if (_isRecordingVoiceNote) await _stopVoiceRecording();
    if (!mounted) return;
    final method = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      isScrollControlled: true,
      builder: (sheetContext) {
        const methods = <(String, IconData, String, Color, Color)>[
          (
            'UPI',
            Icons.qr_code_2_rounded,
            'Scan or pay with a UPI app',
            Color(0xFF1769E0),
            Color(0xFFEAF1FF),
          ),
          (
            'Cash',
            Icons.payments_outlined,
            'Cash received from the customer',
            Color(0xFF168A59),
            Color(0xFFEAF8F0),
          ),
          (
            'Card',
            Icons.credit_card_rounded,
            'Card or card machine payment',
            Color(0xFF7654C7),
            Color(0xFFF1EDFF),
          ),
        ];

        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD7E0E9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF8F0),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        color: Color(0xFF168A59),
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Record payment',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Choose how the customer paid',
                            style: TextStyle(
                              color: Color(0xFF718096),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close_rounded),
                      color: const Color(0xFF718096),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0B6048), Color(0xFF168A59)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REMAINING BALANCE',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹$_balance',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Confirm only after you have received the payment.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Payment method',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final (label, icon, detail, accent, tint) in methods)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(17),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(17),
                        onTap: () => Navigator.pop(sheetContext, label),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE4EAF1)),
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: tint,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(icon, color: accent, size: 23),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      label,
                                      style: const TextStyle(
                                        color: _navy,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      detail,
                                      style: const TextStyle(
                                        color: Color(0xFF718096),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 15,
                                color: accent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 2),
                Center(
                  child: TextButton.icon(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: const Text('Not received yet'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF53677D),
                    ),
                  ),
                ),
                const Center(
                  child: Text(
                    'Demo only · No money is transferred',
                    style: TextStyle(color: Color(0xFF91A0B0), fontSize: 10),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        );
      },
    );
    if (method == null || !mounted) return;
    setState(() {
      _paymentMethod = method;
      _stage = _EstimateStage.paid;
    });
    widget.onJobCompleted(
      CompletedDemoJob(
        customerDescription: widget.customerDescription,
        estimateTotal: _subtotal,
        serviceCharges: _laborTotal,
        partsTotal: _partsTotal,
        inspectionFeeCredit: _inspectionCredit.clamp(0, _subtotal),
        balanceCollected: _balance,
        paymentMethod: method,
        issueTitle: _resolvedJobIssueTitle(
          savedTitle: _sampleJobIssueTitle,
          problemNames: _selectedRows.map((row) => row.issue.problem),
          customerDescription: widget.customerDescription,
        ),
        customerName: 'Mrs. Sharma',
        serviceArea: 'Indiranagar',
        completedAt: DateTime.now(),
        completionNote: _completionNoteController.text.trim(),
        voiceNotePath: _voiceNotePath,
        voiceNoteDurationMs: _voiceNoteDurationMs,
        beforeWorkPhotoPaths: List.unmodifiable(_beforeWorkPhotoPaths),
        afterWorkPhotoPaths: List.unmodifiable(_afterWorkPhotoPaths),
        beforeWorkPhotos: List.unmodifiable(_beforeWorkPhotos),
        afterWorkPhotos: List.unmodifiable(_afterWorkPhotos),
        repairs: [
          for (final row in _selectedRows)
            CompletedRepairLine(
              problem: row.issue.problem,
              diagnosis: row.issue.diagnosis,
              action: row.action.name,
              quantity: _quantityFor(row.issue, row.action),
              unitLabel: row.action.unitLabel,
              serviceCharge:
                  row.action.serviceCharge *
                  _quantityFor(row.issue, row.action),
              partsTotal:
                  _partAmount(row.issue, row.action) *
                  _quantityFor(row.issue, row.action),
              partDescription: row.action.partLabel,
            ),
        ],
      ),
    );
  }

  Widget _issueCard(int index, _EstimateIssue issue) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Problem ${index + 1}',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_issues.length > 1)
                IconButton(
                  onPressed: _sent
                      ? null
                      : () => setState(() => _issues.removeAt(index)),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFF718096),
                  ),
                  tooltip: 'Remove problem',
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Problem reported',
            style: TextStyle(
              color: Color(0xFF526579),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey('problem-$index-${issue.problem}'),
            initialValue: issue.problem,
            isExpanded: true,
            decoration: _dropdownDecoration(),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Select the additional problem found'),
              ),
              ...fixoraElectricalProblems.map(
                (problem) => DropdownMenuItem(
                  value: problem.name,
                  child: Text(
                    problem.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: _sent
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      issue.problem = value;
                      issue.diagnosis = '';
                      issue.selectedActionIds.clear();
                      issue.materialOverrides.clear();
                      issue.quantities.clear();
                    });
                  },
          ),
          const SizedBox(height: 14),
          const Text(
            'Your diagnosis',
            style: TextStyle(
              color: Color(0xFF526579),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            key: ValueKey(
              'diagnosis-$index-${issue.problem}-${issue.diagnosis}',
            ),
            initialValue: issue.diagnosis,
            isExpanded: true,
            decoration: _dropdownDecoration(),
            items: [
              const DropdownMenuItem(
                value: '',
                child: Text('Choose after inspection'),
              ),
              ...?_problemFor(issue)?.diagnoses.map(
                (diagnosis) => DropdownMenuItem(
                  value: diagnosis.name,
                  child: Text(diagnosis.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: _sent || issue.problem.isEmpty
                ? null
                : (value) {
                    if (value == null) return;
                    setState(() {
                      issue.diagnosis = value;
                      issue.selectedActionIds.clear();
                      issue.materialOverrides.clear();
                      issue.quantities.clear();
                    });
                  },
          ),
          const SizedBox(height: 14),
          const Text(
            'Repair actions needed',
            style: TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Select one or more actions for this problem.',
            style: TextStyle(color: Color(0xFF718096), fontSize: 11),
          ),
          const SizedBox(height: 7),
          if (_diagnosisFor(issue) == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Select a problem and complete the diagnosis after inspection to see matching repairs.',
                style: TextStyle(color: Color(0xFF718096), fontSize: 11),
              ),
            ),
          for (final action
              in _diagnosisFor(issue)?.actions ??
                  const <ElectricalRepairAction>[])
            _repairCheckbox(issue, action),
        ],
      ),
    );
  }

  Widget _repairCheckbox(_EstimateIssue issue, ElectricalRepairAction action) {
    final selected = issue.selectedActionIds.contains(action.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.white,
            child: CheckboxListTile(
              value: selected,
              onChanged: _sent
                  ? null
                  : (checked) => setState(() {
                      if (checked == true) {
                        issue.selectedActionIds.add(action.id);
                      } else {
                        issue.selectedActionIds.remove(action.id);
                      }
                    }),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.trailing,
              activeColor: _blue,
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      action.name,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (action.suggested)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF8F0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Suggested',
                        style: TextStyle(
                          color: Color(0xFF219653),
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Text(
                'Service ₹${action.serviceCharge}${action.unitLabel == 'per job' ? '' : ' ${action.unitLabel}'}  +  ${action.partPrice == null ? 'part price to confirm' : 'part ref. ₹${action.partPrice}'}',
                style: const TextStyle(color: Color(0xFF718096), fontSize: 10),
              ),
              dense: true,
            ),
          ),
          if (selected && action.partPrice == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 48, 8),
              child: TextFormField(
                key: ValueKey('${issue.id}-${action.id}'),
                initialValue: issue.materialOverrides[action.id]?.toString(),
                enabled: !_sent,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: action.partLabel,
                  prefixText: '₹ ',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => setState(() {
                  final amount = int.tryParse(value.trim());
                  if (amount == null) {
                    issue.materialOverrides.remove(action.id);
                  } else {
                    issue.materialOverrides[action.id] = amount;
                  }
                }),
              ),
            )
          else if (selected && action.note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 48, 8),
              child: Text(
                action.note!,
                style: const TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
          if (selected && action.unitLabel == 'per 5m')
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 48, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Length (5m units)',
                      style: TextStyle(color: Color(0xFF526579), fontSize: 11),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _sent || _quantityFor(issue, action) <= 1
                        ? null
                        : () => setState(
                            () => issue.quantities[action.id] =
                                _quantityFor(issue, action) - 1,
                          ),
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    tooltip: 'Reduce length',
                  ),
                  Text(
                    '${_quantityFor(issue, action)} × 5m',
                    style: const TextStyle(
                      color: _navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _sent
                        ? null
                        : () => setState(
                            () => issue.quantities[action.id] =
                                _quantityFor(issue, action) + 1,
                          ),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    tooltip: 'Add 5 metres',
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _dropdownDecoration() => InputDecoration(
    filled: true,
    fillColor: const Color(0xFFF9FBFD),
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: Color(0xFFE7ECF2)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: Color(0xFFE7ECF2)),
    ),
  );

  Widget _estimateSummary() {
    final hasActions = _selectedRows.isNotEmpty;
    final receiptReady =
        _stage == _EstimateStage.workComplete || _stage == _EstimateStage.paid;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7ECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            receiptReady ? 'Final receipt' : 'Estimate summary',
            style: TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          if (!hasActions)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Select repair actions above to build the estimate.',
                style: TextStyle(color: Color(0xFF718096), fontSize: 12),
              ),
            ),
          if (hasActions) ...[
            for (final row in _selectedRows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _summaryLine(
                  '${row.issue.problem}: ${row.action.name}${row.action.unitLabel == 'per 5m' ? ' (${_quantityFor(row.issue, row.action)} × 5m)' : ''}',
                  (row.action.serviceCharge +
                          _partAmount(row.issue, row.action)) *
                      _quantityFor(row.issue, row.action),
                ),
              ),
            const Divider(height: 20),
            _summaryLine('Service charges', _laborTotal),
            const SizedBox(height: 8),
            _summaryLine('Parts total', _partsTotal),
            const Divider(height: 20),
            _summaryLine('Subtotal', _subtotal, bold: true),
            const SizedBox(height: 8),
            _summaryLine(
              'Inspection fee credit (once)',
              -_inspectionCredit,
              color: const Color(0xFF219653),
            ),
            if (receiptReady) ...[
              const Divider(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Payment status',
                      style: TextStyle(
                        color: Color(0xFF526579),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    _stage == _EstimateStage.paid ? 'PAID' : '₹$_balance due',
                    style: TextStyle(
                      color: _stage == _EstimateStage.paid
                          ? const Color(0xFF219653)
                          : const Color(0xFFB77900),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              if (_stage == _EstimateStage.paid) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Paid by',
                        style: TextStyle(
                          color: Color(0xFF526579),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      _paymentMethod ?? '',
                      style: const TextStyle(
                        color: Color(0xFF219653),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
              if (_completionNoteController.text.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Completion note',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _completionNoteController.text.trim(),
                  style: const TextStyle(
                    color: Color(0xFF526579),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ],
            const Divider(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'BALANCE DUE',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 12,
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '₹$_balance',
                  style: const TextStyle(
                    color: _blue,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Indicative Bengaluru service benchmarks. Part references are model-specific; confirm exact rating, brand, quantity and local price. Repair selection and estimate are saved on this device only in this demo.',
            style: TextStyle(
              color: Color(0xFF718096),
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(
    String label,
    int amount, {
    bool bold = false,
    Color? color,
  }) {
    final value = amount < 0 ? '-₹${-amount}' : '₹$amount';
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color ?? const Color(0xFF526579),
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color ?? _navy,
            fontSize: bold ? 14 : 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
