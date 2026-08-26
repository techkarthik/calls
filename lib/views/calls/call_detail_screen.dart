import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/file_helper.dart';
import '../../models/attachment_model.dart';
import '../../models/client_call_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../widgets/attachment_viewer.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/priority_badge.dart';
import '../widgets/status_chip.dart';

class CallDetailScreen extends StatefulWidget {
  final String callId;

  const CallDetailScreen({super.key, required this.callId});

  @override
  State<CallDetailScreen> createState() => _CallDetailScreenState();
}

class _CallDetailScreenState extends State<CallDetailScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final List<AttachmentModel> _pendingAttachments = [];
  bool _isSending = false;
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CallProvider>().fetchCallDetail(widget.callId);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 100,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickAttachment() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        for (final file in result.files) {
          String? base64Data;
          if (file.bytes != null) {
            base64Data = FileHelper.bytesToBase64(file.bytes!);
          }
          _pendingAttachments.add(
            AttachmentModel(
              id: _uuid.v4(),
              fileName: file.name,
              fileSize: file.size,
              fileType: file.extension ?? 'file',
              base64Data: base64Data,
            ),
          );
        }
        setState(() {});
      }
    } catch (e) {
      debugPrint('Attachment pick error: $e');
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pendingAttachments.isEmpty) return;

    setState(() => _isSending = true);

    final auth = context.read<AuthProvider>();
    final callProvider = context.read<CallProvider>();

    final success = await callProvider.addCallMessage(
      callId: widget.callId,
      senderUsername: auth.currentUser?.username ?? 'Agent',
      message: text.isNotEmpty ? text : 'Attached ${_pendingAttachments.length} file(s)',
      attachments: List.from(_pendingAttachments),
    );

    if (success) {
      _messageController.clear();
      _pendingAttachments.clear();
      setState(() => _isSending = false);
      Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
    } else {
      setState(() => _isSending = false);
    }
  }

  Future<void> _changeStatus(String newStatus) async {
    final auth = context.read<AuthProvider>();
    final callProvider = context.read<CallProvider>();

    final success = await callProvider.updateCallStatus(
      callId: widget.callId,
      newStatus: newStatus,
      senderUsername: auth.currentUser?.username ?? 'Agent',
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newStatus == 'Completed'
              ? 'Call marked as COMPLETED and moved to Archive!'
              : 'Status updated to $newStatus'),
          backgroundColor: newStatus == 'Completed' ? AppColors.accent : AppColors.primaryLight,
        ),
      );

      if (newStatus == 'Completed') {
        Navigator.pop(context);
      }
    }
  }

  void _confirmDelete(ClientCallModel call) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Call?'),
        content: Text('Are you sure you want to delete the record for "${call.clientName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.priorityHigh),
            onPressed: () async {
              Navigator.pop(ctx);
              final callProvider = context.read<CallProvider>();
              await callProvider.deleteCall(call.id);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Call deleted')),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final callProvider = context.watch<CallProvider>();
    final auth = context.watch<AuthProvider>();
    final call = callProvider.selectedCall;

    if (callProvider.isDetailLoading && call == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Call Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (call == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Call Details')),
        body: const Center(child: Text('Call not found')),
      );
    }

    final currentUsername = auth.currentUser?.username ?? '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryDark,
              child: Text(
                call.clientName.isNotEmpty ? call.clientName[0].toUpperCase() : '?',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    call.clientName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Assigned to: ${call.assignedUser}',
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Quick status dropdown menu
          PopupMenuButton<String>(
            tooltip: 'Change Status',
            icon: const Icon(Icons.swap_horiz_rounded),
            onSelected: _changeStatus,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'Pending', child: Text('Mark as Pending')),
              PopupMenuItem(value: 'Need More Info', child: Text('Mark as Need More Info')),
              PopupMenuItem(value: 'Cancelled', child: Text('Mark as Cancelled')),
              PopupMenuItem(value: 'Completed', child: Text('Mark as Completed')),
            ],
          ),
          if (auth.isAdmin)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete Call',
              onPressed: () => _confirmDelete(call),
            ),
        ],
      ),
      body: Column(
        children: [
          // Quick Status Transition Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDark ? AppColors.darkSurface : const Color(0xFFF0F2F5),
            child: Row(
              children: [
                Text(
                  'Status:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['Pending', 'Need More Info', 'Cancelled', 'Completed'].map((s) {
                        final isCurrent = call.status.toLowerCase() == s.toLowerCase();
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: StatusChip(
                            status: s,
                            isSelected: isCurrent,
                            onTap: isCurrent ? null : () => _changeStatus(s),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Conversation & Call Info Body
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              children: [
                // Top Client Requirement Overview Card
                Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                PriorityBadge(priority: call.priority),
                                const SizedBox(width: 8),
                                StatusChip(status: call.status),
                              ],
                            ),
                            Text(
                              DateFormatter.formatFullDateTime(call.createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Original Requirement:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.accent : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          call.requirement,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                        if (call.attachments.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          Text(
                            'Initial Documents & Attachments:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AttachmentViewer(attachments: call.attachments),
                        ],
                      ],
                    ),
                  ),
                ),

                // Date separator
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : const Color(0xFFE1E7E7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ACTIVITY & MESSENGER TIMELINE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                  ),
                ),

                // Updates & Messenger Chat Bubbles
                ...callProvider.selectedCallUpdates.map((update) {
                  final isMe = update.senderUsername.toLowerCase() == currentUsername.toLowerCase();
                  return ChatBubble(update: update, isMe: isMe);
                }),
              ],
            ),
          ),

          // Pending Attachments Tray
          if (_pendingAttachments.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              color: isDark ? AppColors.darkSurface : Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attachments to send:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AttachmentViewer(
                    attachments: _pendingAttachments,
                    isEditable: true,
                    onRemove: (att) => setState(() => _pendingAttachments.remove(att)),
                  ),
                ],
              ),
            ),

          // WhatsApp Bottom Input Composer Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : const Color(0xFFF0F2F5),
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  width: 0.8,
                ),
              ),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  // Attachment Paperclip Button
                  IconButton(
                    icon: const Icon(Icons.attach_file_rounded),
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    onPressed: _pickAttachment,
                    tooltip: 'Attach document/media',
                  ),

                  // Message Input Field
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type an update note or message...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        filled: true,
                        fillColor: isDark ? AppColors.darkCard : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // WhatsApp Send Floating Action Button
                  Material(
                    color: AppColors.accent,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _isSending ? null : _sendMessage,
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: _isSending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
