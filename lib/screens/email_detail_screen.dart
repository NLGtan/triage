// lib/screens/email_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/email_notification.dart';
import '../services/n8n_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_badge.dart';

class EmailDetailScreen extends StatefulWidget {
  final EmailNotification email;
  final VoidCallback onStatusChanged;

  const EmailDetailScreen({
    super.key,
    required this.email,
    required this.onStatusChanged,
  });

  @override
  State<EmailDetailScreen> createState() => _EmailDetailScreenState();
}

class _EmailDetailScreenState extends State<EmailDetailScreen> {
  final TextEditingController _replyController = TextEditingController();
  bool _isLoading = false;
  bool _isClosing = false;

  final List<String> _quickReplies = [
    'Got it, thanks!',
    'I will look into this.',
    'On it right now.',
    'Please send more details.',
    'Can we discuss this later?',
  ];

  @override
  void initState() {
    super.initState();
    _replyController.text =
        'Hi,\n\nThank you for your email. I will get back to you shortly.\n\nBest regards,\nNeithan';
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<bool> _handlePop() async {
    if (_isClosing) return false;
    setState(() => _isClosing = true);
    return true; // proceed with pop
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: widget.email.snippet));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard')),
    );
  }

  Future<void> _handleReply() async {
    if (_replyController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);

    final success = await N8nService.replyToEmail(
      messageId: widget.email.messageId,
      fromEmail: widget.email.from,
      replyBody: _replyController.text,
    );

    if (success) {
      await StorageService.updateStatus(widget.email.messageId,
          isReplied: true);
      widget.onStatusChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reply sent'),
            backgroundColor: AppTheme.statusGreen,
          ),
        );
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send. Check n8n.'),
            backgroundColor: AppTheme.statusRed,
          ),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Email'),
        content: const Text('This will delete the email from your inbox.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.statusRed,
              foregroundColor: Theme.of(context).colorScheme.surface,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isLoading = true);

    final success =
        await N8nService.deleteEmail(messageId: widget.email.messageId);

    if (success) {
      await StorageService.updateStatus(widget.email.messageId,
          isDeleted: true);
      widget.onStatusChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email deleted'),
          ),
        );
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Action failed'),
            backgroundColor: AppTheme.statusRed,
          ),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _handleMarkAsRead() async {
    setState(() => _isLoading = true);
    final success =
        await N8nService.markAsRead(messageId: widget.email.messageId);

    if (success) {
      await StorageService.updateStatus(widget.email.messageId, isRead: true);
      widget.onStatusChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Marked as read')),
        );
      }
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.email;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _handlePop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              _buildAppBar(email),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(email),
                      const SizedBox(height: 36),
                      _buildContent(email),
                      const SizedBox(height: 36),
                      _buildActionsRow(),
                      const SizedBox(height: 36),
                      if (!email.isDeleted && !email.isReplied) ...[
                        _buildReplySection(),
                        const SizedBox(height: 40),
                      ],
                      if (email.isReplied && !email.isDeleted)
                        _buildRepliedBanner(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(EmailNotification email) {
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      titleSpacing: 24,
      title: Row(
        children: [
          GestureDetector(
            onTap: () async {
              final shouldPop = await _handlePop();
              if (shouldPop && mounted) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.grey100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(EmailNotification email) {
    final theme = Theme.of(context);
    final senderName = email.from.split('<').first.trim();
    final senderInitial =
        senderName.isNotEmpty ? senderName[0].toUpperCase() : '?';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NOTIFICATION',
          style: GoogleFonts.dmMono(
            color: AppTheme.grey400,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Hero(
          tag: 'subject_${email.messageId}',
          child: Material(
            color: Colors.transparent,
            child: Text(
              email.subject,
              style: GoogleFonts.sora(
                color: theme.colorScheme.onSurface,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.grey100,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Hero(
                tag: 'avatar_${email.messageId}',
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  alignment: Alignment.center,
                  child: Material(
                    color: Colors.transparent,
                    child: Text(
                      senderInitial,
                      style: GoogleFonts.sora(
                        color: theme.colorScheme.surface,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      senderName,
                      style: GoogleFonts.sora(
                        color: theme.colorScheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email
                          .from, // assuming this includes the raw email if available
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppTheme.grey400,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            AppBadge(
              label: _categoryLabel(email.categoryEnum),
              color: email.categoryColor,
              backgroundColor:
                  email.categoryColor.withValues(alpha: 0.12),
            ),
            const SizedBox(width: 8),
            if (email.subcategory.isNotEmpty &&
                email.subcategory != 'general') ...[
              AppBadge(
                label: email.formattedSubcategory,
                color: email.categoryColor,
              ),
              const SizedBox(width: 8),
            ],
            AppBadge(
              label: _priorityLabel(email.priorityEnum),
              color: _priorityColor(email.priorityEnum),
              backgroundColor:
                  _priorityColor(email.priorityEnum).withValues(alpha: 0.12),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildContent(EmailNotification email) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('MESSAGE BODY',
                style: GoogleFonts.dmMono(
                  color: AppTheme.grey400,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                )),
            IconButton(
              onPressed: _copyToClipboard,
              icon: const Icon(Icons.copy_rounded,
                  color: AppTheme.grey400, size: 18),
              tooltip: 'Copy',
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.grey100,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          ),
          child: SelectableText(
            email.snippet,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              height: 1.7,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionsRow() {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleDelete,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.statusRed.withValues(alpha: 0.1),
                foregroundColor: AppTheme.statusRed,
                elevation: 0,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text('Delete',
                  style: GoogleFonts.sora(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleMarkAsRead,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A1916),
                foregroundColor: Theme.of(context).colorScheme.surface,
                elevation: 4,
                shadowColor: Colors.black12,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text('Mark Done',
                  style: GoogleFonts.sora(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReplySection() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('QUICK REPLY',
            style: GoogleFonts.dmMono(
              color: AppTheme.grey400,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            )),
        const SizedBox(height: 16),

        // Quick reply chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _quickReplies.map((reply) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  label: Text(reply),
                  onPressed: () =>
                      setState(() => _replyController.text = reply),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),

        // Text field
        TextField(
          controller: _replyController,
          maxLines: null,
          minLines: 4,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurface),
          decoration: const InputDecoration(
            hintText: 'Compose your reply...',
          ),
        ),
        const SizedBox(height: 24),

        // Send button — solid black pill
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleReply,
            child: _isLoading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.surface,
                        strokeWidth: 2),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.send_rounded, size: 18),
                      SizedBox(width: 10),
                      Text('Send Reply'),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildRepliedBanner() {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.statusGreen.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppTheme.statusGreen, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Reply sent for this email.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppTheme.statusGreen,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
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

  String _priorityLabel(EmailPriority p) {
    switch (p) {
      case EmailPriority.high:
        return 'High Priority';
      case EmailPriority.medium:
        return 'Normal';
      case EmailPriority.low:
        return 'Low Priority';
    }
  }

  Color _priorityColor(EmailPriority p) {
    switch (p) {
      case EmailPriority.high:
        return AppTheme.statusRed;
      case EmailPriority.medium:
        return AppTheme.grey500;
      case EmailPriority.low:
        return AppTheme.grey400; // slightly dimmer for low
    }
  }
}
