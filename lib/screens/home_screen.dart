// lib/screens/home_screen.dart

import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../models/email_notification.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';
import 'email_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  List<EmailNotification> _emails = [];
  bool _isLoading = true;
  String? _fcmToken;
  EmailCategory? _filterCategory;
  StreamSubscription? _updateSubscription;
  StreamSubscription? _payloadSubscription;

  List<EmailNotification> get _filtered {
    if (_filterCategory == null) return _emails;
    return _emails.where((e) => e.categoryEnum == _filterCategory).toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _loadFcmToken();
    _updateSubscription = NotificationService.updateStream.stream.listen((_) {
      _load();
    });
    _payloadSubscription =
        NotificationService.payloadStream.stream.listen((payload) {
      if (payload != null) _handlePayload(payload);
    });
    _checkInitialNotification();
  }

  int _getCategoryCount(EmailCategory? cat) {
    if (cat == null) return _emails.length;
    return _emails.where((e) => e.categoryEnum == cat).length;
  }

  String _getFilterLabel(EmailCategory c) {
    switch (c) {
      case EmailCategory.school:
        return 'School';
      case EmailCategory.finance:
        return 'Finance';
      case EmailCategory.system:
        return 'System';
      case EmailCategory.work:
        return 'Work';
      case EmailCategory.unknown:
        return 'Other';
    }
  }

  Future<void> _checkInitialNotification() async {
    final payload = await NotificationService.getInitialPayload();
    if (payload != null) {
      _handlePayload(payload);
    }
  }

  Future<void> _handlePayload(String messageId) async {
    final all = await StorageService.getAll();
    try {
      final email = all.firstWhere((e) => e.messageId == messageId);
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                EmailDetailScreen(email: email, onStatusChanged: _load),
          ),
        );
      }
    } catch (_) {
      // not found
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateSubscription?.cancel();
    _payloadSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final emails = await StorageService.getAll();
    setState(() {
      _emails = emails;
      _isLoading = false;
    });
  }

  Future<void> _loadFcmToken() async {
    final token = await NotificationService.getToken();
    setState(() => _fcmToken = token);
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All'),
        content:
            const Text('Remove all notification history from this device?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.statusRed,
              foregroundColor: Theme.of(context).colorScheme.surface,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await StorageService.clearAll();
      _load();
    }
  }

  void _showTokenDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return AlertDialog(
          title: const Text('Device Token'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Use this token in your n8n workflow.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.grey100,
                  borderRadius: BorderRadius.circular(AppTheme.radiusInput),
                ),
                child: SelectableText(
                  _fcmToken ?? 'Generating...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFilterStrip(),
          _buildActiveContextBar(),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.onSurface,
                        strokeWidth: 2))
                : _filtered.isEmpty
                    ? _buildEmpty()
                    : _buildList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterStrip() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            clipBehavior: Clip.none,
            children: [
              _FilterPill(
                label: 'All',
                count: _getCategoryCount(null),
                color: const Color(0xFF1A1916),
                selected: _filterCategory == null,
                onTap: () => setState(() => _filterCategory = null),
              ),
              _FilterPill(
                label: 'Work',
                count: _getCategoryCount(EmailCategory.work),
                color: const Color(0xFF9B6AD4),
                selected: _filterCategory == EmailCategory.work,
                onTap: () =>
                    setState(() => _filterCategory = EmailCategory.work),
              ),
              _FilterPill(
                label: 'School',
                count: _getCategoryCount(EmailCategory.school),
                color: const Color(0xFF6A8FD4),
                selected: _filterCategory == EmailCategory.school,
                onTap: () =>
                    setState(() => _filterCategory = EmailCategory.school),
              ),
              _FilterPill(
                label: 'Finance',
                count: _getCategoryCount(EmailCategory.finance),
                color: const Color(0xFF6AD4A0),
                selected: _filterCategory == EmailCategory.finance,
                onTap: () =>
                    setState(() => _filterCategory = EmailCategory.finance),
              ),
              _FilterPill(
                label: 'System',
                count: _getCategoryCount(EmailCategory.system),
                color: const Color(0xFFD4B56A),
                selected: _filterCategory == EmailCategory.system,
                onTap: () =>
                    setState(() => _filterCategory = EmailCategory.system),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveContextBar() {
    final isActive = _filterCategory != null;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return SizeTransition(
          sizeFactor: animation,
          axisAlignment: -1.0,
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
                      .animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: isActive
          ? Container(
              key: const ValueKey('context_bar'),
              padding: const EdgeInsets.symmetric(vertical: 12),
              margin: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              decoration: const BoxDecoration(
                color: Colors.transparent,
              ),
              child: Row(
                children: [
                  Text('Showing ',
                      style: GoogleFonts.sora(
                          color: AppTheme.grey500, fontSize: 13)),
                  Text('${_getFilterLabel(_filterCategory!)} ',
                      style: GoogleFonts.sora(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  Text('inbox',
                      style: GoogleFonts.sora(
                          color: AppTheme.grey500, fontSize: 13)),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _filterCategory = null),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text('RESET',
                          style: GoogleFonts.dmMono(
                              color: AppTheme.grey400,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.0)),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(key: ValueKey('empty_bar')),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final theme = Theme.of(context);
    final urgentCount = _emails
        .where((e) =>
            !e.isDeleted &&
            !e.isReplied &&
            e.priorityEnum == EmailPriority.high)
        .length;

    return AppBar(
      toolbarHeight: 60,
      titleSpacing: 24,
      title: Text(
        'TRIAGE',
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 4.0,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.settings_outlined, size: 20),
          tooltip: 'AI Settings',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.key_rounded, size: 20),
          onPressed: _showTokenDialog,
          tooltip: 'Device Token',
        ),
        if (_emails.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.delete_rounded, size: 20),
            onPressed: _clearAll,
            tooltip: 'Clear All',
          ),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(40),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Row(
            children: [
              Text(
                '${_emails.length} notifications',
                style: theme.textTheme.displaySmall,
              ),
              if (urgentCount > 0)
                Container(
                  margin: const EdgeInsets.only(left: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.statusRed,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$urgentCount urgent',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.grey100,
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              ),
              child: const Icon(Icons.inbox_rounded,
                  size: 36, color: AppTheme.grey400),
            ),
            const SizedBox(height: 32),
            Text('All clear', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'New work emails will\nappear here in real-time.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      color: Theme.of(context).colorScheme.onSurface,
      backgroundColor: Theme.of(context).colorScheme.surface,
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        itemCount: _filtered.length,
        itemBuilder: (ctx, i) {
          final email = _filtered[i];
          return TweenAnimationBuilder<double>(
            duration: Duration(milliseconds: 300 + (i * 100).clamp(0, 500)),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (ctx, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - value)),
                  child: child,
                ),
              );
            },
            child: RepaintBoundary(
              child: Dismissible(
                key: Key(email.messageId),
                background: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.statusRed.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  ),
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 28),
                  child: const Icon(Icons.delete_rounded,
                      color: AppTheme.statusRed, size: 22),
                ),
                direction: DismissDirection.endToStart,
                onDismissed: (_) async {
                  debugPrint(
                      '[HomeScreen] Local removal only - messageId: ${email.messageId}');
                  setState(() => _emails
                      .removeWhere((e) => e.messageId == email.messageId));
                  await StorageService.deleteSingle(email.messageId);
                  if (mounted) {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Removed'),
                        action: SnackBarAction(
                          label: 'UNDO',
                          textColor: Theme.of(context).colorScheme.surface,
                          onPressed: () async {
                            setState(() {
                              _emails.add(email);
                              _emails.sort((a, b) =>
                                  b.receivedAt.compareTo(a.receivedAt));
                            });
                            await StorageService.save(email);
                          },
                        ),
                      ),
                    );
                  }
                },
                child: _EmailCard(
                  email: email,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      CupertinoPageRoute(
                        builder: (context) => EmailDetailScreen(
                          email: email,
                          onStatusChanged: _load,
                        ),
                      ),
                    );
                    _load();
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const curve = Cubic(0.34, 1.56, 0.64, 1);
    const duration = Duration(milliseconds: 500);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: selected ? 1.04 : 1.0,
        duration: duration,
        curve: curve,
        child: AnimatedContainer(
          duration: duration,
          curve: curve,
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? color : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? Colors.transparent : const Color(0xFFE4E1DA),
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? color.withValues(alpha: 0.3)
                    : Colors.transparent,
                blurRadius: 0,
                offset: Offset.zero,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dot
              AnimatedScale(
                scale: selected ? 1.3 : 1.0,
                duration: duration,
                curve: curve,
                child: AnimatedContainer(
                  duration: duration,
                  curve: curve,
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? Colors.white : color,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Label
              AnimatedDefaultTextStyle(
                duration: duration,
                curve: curve,
                style: GoogleFonts.sora(
                  color: selected ? Colors.white : const Color(0xFF1A1916),
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
                child: Text(label),
              ),
              const SizedBox(width: 6),
              // Badge
              AnimatedContainer(
                duration: duration,
                curve: curve,
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.2)
                      : const Color(0xFFE4E1DA).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: curve,
                  style: GoogleFonts.dmMono(
                    color: selected ? Colors.white : const Color(0xFF737373),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                  child: Text(count.toString()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Email Card ──────────────────────────────────────────────
class _EmailCard extends StatefulWidget {
  final EmailNotification email;
  final VoidCallback onTap;

  const _EmailCard({required this.email, required this.onTap});

  @override
  State<_EmailCard> createState() => _EmailCardState();
}

class _EmailCardState extends State<_EmailCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = widget.email;

    String status = 'NEW';
    Color badgeColor = theme.colorScheme.onSurface;

    if (email.isDeleted) {
      status = 'DELETED';
      badgeColor = AppTheme.statusRed;
    } else if (email.isReplied) {
      status = 'REPLIED';
      badgeColor = AppTheme.statusGreen;
    } else if (email.isRead) {
      status = 'READ';
      badgeColor = AppTheme.grey400;
    }

    final senderName = email.from.split('<').first.trim();
    final senderInitial =
        senderName.isNotEmpty ? senderName[0].toUpperCase() : '?';
    final isActive = !email.isRead && !email.isReplied && !email.isDeleted;

    return ScaleTransition(
        scale: _scaleAnimation,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Material(
            color: AppTheme.grey100,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            child: InkWell(
              onTapDown: (_) => _pressController.forward(),
              onTapUp: (_) {
                _pressController.reverse();
                widget.onTap();
              },
              onTapCancel: () => _pressController.reverse(),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              splashColor: AppTheme.grey200,
              highlightColor: AppTheme.grey200,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Subject ──
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 10, top: 6),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: email.priorityEnum == EmailPriority.high
                                ? AppTheme.statusRed
                                : AppTheme.grey500,
                            boxShadow: email.priorityEnum == EmailPriority.high
                                ? [
                                    BoxShadow(
                                      color: AppTheme.statusRed
                                          .withValues(alpha: 0.6),
                                      blurRadius: 6,
                                      spreadRadius: 1,
                                    )
                                  ]
                                : null,
                          ),
                        ),
                        Expanded(
                          child: Hero(
                            tag: 'subject_${email.messageId}',
                            child: Material(
                              color: Colors.transparent,
                              child: Text(
                                email.subject,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: isActive
                                      ? theme.colorScheme.onSurface
                                      : AppTheme.grey500,
                                  fontWeight: isActive
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeago.format(email.receivedAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.grey400,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // ── Sender row ──
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Hero(
                          tag: 'avatar_${email.messageId}',
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onSurface,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.center,
                            child: Material(
                              color: Colors.transparent,
                              child: Text(
                                senderInitial,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.surface,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            senderName,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: email.priorityEnum == EmailPriority.high
                                  ? AppTheme.statusRed
                                  : AppTheme.grey500,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // ── Snippet ──
                    Text(
                      email.snippet,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.grey400,
                        fontSize: 12,
                        height: 1.4,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),

                    // ── Badges ──
                    Row(
                      children: [
                        AppBadge(
                          label: _categoryLabel(email.categoryEnum),
                          color: email.categoryColor,
                        ),
                        const SizedBox(width: 8),
                        if (email.subcategory.isNotEmpty &&
                            email.subcategory != 'general') ...[
                          AppBadge(
                            label: email.formattedSubcategory,
                            color: email.categoryColor,
                            isOutlined: true,
                          ),
                        ],
                        AppBadge(
                          label: status,
                          color: badgeColor,
                        ),
                        const Spacer(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ));
  }

  String _categoryLabel(EmailCategory c) {
    switch (c) {
      case EmailCategory.school:
        return 'School';
      case EmailCategory.finance:
        return 'Finance';
      case EmailCategory.system:
        return 'System';
      case EmailCategory.work:
        return 'Work';
      case EmailCategory.unknown:
        return 'Other';
    }
  }

}
