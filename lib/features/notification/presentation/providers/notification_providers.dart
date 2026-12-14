import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamrospace/core/config/app_config.dart';
import 'package:hamrospace/core/di/core_providers.dart';
import 'package:hamrospace/core/mock/mock_repositories.dart';
import 'package:hamrospace/core/pagination/page_result.dart';
import 'package:hamrospace/core/pagination/paged_notifier.dart';
import 'package:hamrospace/core/result/result.dart';
import 'package:hamrospace/features/auth/presentation/providers/auth_controller.dart';
import 'package:hamrospace/features/booking/presentation/providers/booking_providers.dart';
import 'package:hamrospace/features/notification/data/datasources/notification_remote_data_source.dart';
import 'package:hamrospace/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:hamrospace/features/notification/domain/entities/app_notification.dart';
import 'package:hamrospace/features/notification/domain/repositories/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (AppConfig.useMockApi) return MockNotificationRepository();
  return NotificationRepositoryImpl(
    NotificationRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

/// null = All, otherwise filter by category.
final notificationCategoryFilterProvider =
    StateProvider<NotificationCategory?>((ref) => null);

final Set<String> _osShownNotificationIds = <String>{};
final Set<String> _osShownContentKeys = <String>{};
bool _osNotificationsSeeded = false;

String _contentKey(String title, String body) =>
    '${title.trim()}|${body.trim()}';

class NotificationsNotifier extends PagedNotifier<AppNotification> {

  @override
  PagedState<AppNotification> build() {
    final user = ref.watch(currentUserKeyProvider);
    final _ = ref.watch(notificationCategoryFilterProvider);
    // Guests can view public promotional notifications.
    if (user == null) return super.build();
    return super.build();
  }

  @override
  Future<Result<PageResult<AppNotification>>> fetchPage(int page) async {
    final user = ref.read(currentUserKeyProvider);
    final repo = ref.read(notificationRepositoryProvider);

    if (user == null) {
      return repo.getPublicNotifications(
        page: PageRequest(page: page, size: AppConfig.defaultPageSize),
      );
    }

    final category = ref.read(notificationCategoryFilterProvider);
    final result = await repo.getNotifications(
          category: category,
          page: PageRequest(page: page, size: AppConfig.defaultPageSize),
        );
    result.fold((_) {}, (p) {
      if (page == 0) _maybeShow(p.items);
    });
    return result;
  }

  void _maybeShow(List<AppNotification> items) {
    if (!_osNotificationsSeeded) {
      _osShownNotificationIds.addAll(items.map((e) => e.id));
      _osNotificationsSeeded = true;
      return;
    }
    final local = ref.read(localNotificationServiceProvider);
    final now = DateTime.now();
    for (final n in items) {
      if (_osShownNotificationIds.contains(n.id)) continue;
      _osShownNotificationIds.add(n.id);
      final cKey = _contentKey(n.title, n.message);
      if (_osShownContentKeys.contains(cKey)) continue;
      _osShownContentKeys.add(cKey);
      if (n.read) continue;
      // Only show recent notifications to avoid blasting stale unread items.
      final createdAt = n.createdAt;
      if (createdAt == null || now.difference(createdAt).inMinutes > 10) continue;
      local.show(
        id: n.id.hashCode & 0x7fffffff,
        title: n.title,
        body: n.message,
      );
    }
  }

  Future<void> markAsRead(String id) async {
    final result = await ref.read(notificationRepositoryProvider).markAsRead(id);
    result.fold((_) {}, (_) {
      state = state.copyWith(
        items: state.items
            .map((n) => n.id == id ? n.copyWith(read: true) : n)
            .toList(),
      );
      ref.read(notificationUnreadCountProvider.notifier).refresh();
    });
  }

  Future<void> markAllAsRead() async {
    final result = await ref.read(notificationRepositoryProvider).markAllAsRead();
    result.fold((_) {}, (_) {
      state = state.copyWith(
        items: state.items.map((n) => n.copyWith(read: true)).toList(),
      );
      ref.read(notificationUnreadCountProvider.notifier).refresh();
    });
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, PagedState<AppNotification>>(
        NotificationsNotifier.new);

class NotificationUnreadCountNotifier extends Notifier<int> {
  Timer? _timer;

  @override
  int build() {
    final user = ref.watch(currentUserKeyProvider);
    if (user == null) return 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => refresh());
    ref.onDispose(() => _timer?.cancel());
    Future.microtask(refresh);
    return 0;
  }

  Future<void> refresh() async {
    final user = ref.read(currentUserKeyProvider);
    if (user == null) {
      state = 0;
      return;
    }
    final result = await ref.read(notificationRepositoryProvider).getUnreadCount();
    result.fold((_) {}, (count) async {
      final previous = state;
      state = count;
      // On first seed, just record baseline. On increases, show OS notifications.
      if (!_osNotificationsSeeded) {
        _osNotificationsSeeded = true;
        await _primeShownIds();
        return;
      }
      if (count > previous) {
        await _showNewUnread();
      }
    });
  }

  Future<void> _primeShownIds() async {
    final result = await ref.read(notificationRepositoryProvider).getNotifications(
          page: const PageRequest(page: 0, size: 20),
        );
    result.fold((_) {}, (p) {
      _osShownNotificationIds.addAll(p.items.map((e) => e.id));
    });
  }

  Future<void> _showNewUnread() async {
    final result = await ref.read(notificationRepositoryProvider).getNotifications(
          page: const PageRequest(page: 0, size: 20),
        );
    result.fold((_) {}, (p) {
      final local = ref.read(localNotificationServiceProvider);
      final now = DateTime.now();
      for (final n in p.items) {
        if (_osShownNotificationIds.contains(n.id)) continue;
        _osShownNotificationIds.add(n.id);
        final cKey = _contentKey(n.title, n.message);
        if (_osShownContentKeys.contains(cKey)) continue;
        _osShownContentKeys.add(cKey);
        if (n.read) continue;
        final createdAt = n.createdAt;
      if (createdAt == null || now.difference(createdAt).inMinutes > 10) continue;
        local.show(
          id: n.id.hashCode & 0x7fffffff,
          title: n.title,
          body: n.message,
        );
      }
    });
  }
}

final notificationUnreadCountProvider =
    NotifierProvider<NotificationUnreadCountNotifier, int>(
        NotificationUnreadCountNotifier.new);

bool _pushInitialized = false;

/// Registers FCM token with backend (supports anonymous + logged-in users).
/// Safe no-op when Firebase is not configured.
final pushDeviceRegistrationProvider = Provider<void>((ref) {
  if (_pushInitialized || kIsWeb) return;
  _pushInitialized = true;

  // Re-register when auth state changes (anonymous -> logged in).
  ref.listen(currentUserKeyProvider, (_, __) async {
    try {
      if (Firebase.apps.isEmpty) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      final ds = NotificationRemoteDataSource(ref.read(apiClientProvider));
      await ds.registerDeviceToken(
        token: token,
        platform: Platform.isAndroid ? 'ANDROID' : (Platform.isIOS ? 'IOS' : null),
      );
    } catch (_) {}
  });

  Future.microtask(() async {
    try {
      if (Firebase.apps.isEmpty) return;
      final messaging = FirebaseMessaging.instance;
      final local = ref.read(localNotificationServiceProvider);

      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        final title =
            notification?.title ?? message.data['title']?.toString() ?? 'HamroSpace';
        final body = notification?.body ?? message.data['body']?.toString() ?? '';
        final notificationId = message.data['notificationId']?.toString();
        final hasId = notificationId != null && notificationId.isNotEmpty;
        final cKey = _contentKey(title, body);
        final alreadyShown =
            (hasId && _osShownNotificationIds.contains(notificationId)) ||
                _osShownContentKeys.contains(cKey);
        if (hasId) {
          _osShownNotificationIds.add(notificationId);
        }
        _osShownContentKeys.add(cKey);
        if (!alreadyShown && (title.isNotEmpty || body.isNotEmpty)) {
          final osId = (hasId ? notificationId.hashCode : (title + body).hashCode) &
              0x7fffffff;
          local.show(
            id: osId,
            title: title,
            body: body.isEmpty ? 'You have a new notification' : body,
          );
        }
        ref.read(notificationUnreadCountProvider.notifier).refresh();
        ref.read(myBookingsProvider.notifier).refresh();
        ref.read(incomingRequestsProvider.notifier).refresh();
        ref.read(bookingsRefreshTickProvider.notifier).state++;
      });

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        final ds = NotificationRemoteDataSource(ref.read(apiClientProvider));
        await ds.registerDeviceToken(
          token: token,
          platform: Platform.isAndroid ? 'ANDROID' : (Platform.isIOS ? 'IOS' : null),
        );
      }

      messaging.onTokenRefresh.listen((token) async {
        try {
          final ds = NotificationRemoteDataSource(ref.read(apiClientProvider));
          await ds.registerDeviceToken(
            token: token,
            platform: Platform.isAndroid ? 'ANDROID' : (Platform.isIOS ? 'IOS' : null),
          );
        } catch (_) {}
      });
    } catch (_) {
      // Firebase not configured / no permission / unsupported.
    }
  });
});
