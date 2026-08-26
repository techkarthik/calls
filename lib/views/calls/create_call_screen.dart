import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/file_helper.dart';
import '../../models/attachment_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../widgets/attachment_viewer.dart';

class CreateCallScreen extends StatefulWidget {
  const CreateCallScreen({super.key});

  @override
  State<CreateCallScreen> createState() => _CreateCallScreenState();
}

class _CreateCallScreenState extends State<CreateCallScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clientNameController = TextEditingController();
  final _requirementController = TextEditingController();

  String? _assignedUser;
  String _priority = 'Medium';
  String _status = 'Pending';
  final List<AttachmentModel> _attachments = [];
  bool _isPickingFiles = false;

  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    // Auto-fill assigned user to current user as default
    _assignedUser = auth.currentUser?.username;
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _requirementController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachments() async {
    setState(() => _isPickingFiles = true);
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

          _attachments.add(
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
      debugPrint('File pick error: $e');
    } finally {
      setState(() => _isPickingFiles = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final callProvider = context.read<CallProvider>();

    final assignedTo = _assignedUser ?? auth.currentUser?.username ?? 'Unassigned';

    final success = await callProvider.createCall(
      clientName: _clientNameController.text,
      requirement: _requirementController.text,
      assignedUser: assignedTo,
      priority: _priority,
      status: _status,
      attachments: _attachments,
      createdByUsername: auth.currentUser?.username ?? 'Admin',
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Client call logged for ${_clientNameController.text}!'),
          backgroundColor: AppColors.accent,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final callProvider = context.watch<CallProvider>();

    final userList = auth.allUsers.map((u) => u.username).toList();
    if (auth.currentUser != null && !userList.contains(auth.currentUser!.username)) {
      userList.add(auth.currentUser!.username);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Log New Client Call'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.add_call, color: AppColors.accent, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'New Client Submission',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                  ),
                                ),
                                Text(
                                  'Record client inquiries and requirements',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Error message banner
                      if (callProvider.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.priorityHighBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            callProvider.errorMessage!,
                            style: const TextStyle(color: AppColors.priorityHigh, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Client Name
                      TextFormField(
                        controller: _clientNameController,
                        decoration: const InputDecoration(
                          labelText: 'Client Name *',
                          prefixIcon: Icon(Icons.person_outline),
                          hintText: 'e.g. Acme Corp / Sarah Connor',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return 'Client name is required';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Requirement / Description Text Area
                      TextFormField(
                        controller: _requirementController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Requirement / Call Description *',
                          prefixIcon: Padding(
                            padding: EdgeInsets.only(bottom: 50),
                            child: Icon(Icons.description_outlined),
                          ),
                          hintText: 'Describe client requirement, inquiry details, or action items...',
                          alignLabelWithHint: true,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please describe the requirement';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Assigned User Dropdown
                      DropdownButtonFormField<String>(
                        value: _assignedUser,
                        decoration: const InputDecoration(
                          labelText: 'Assigned User *',
                          prefixIcon: Icon(Icons.assignment_ind_outlined),
                        ),
                        items: userList.map((u) {
                          return DropdownMenuItem(
                            value: u,
                            child: Text(u == auth.currentUser?.username ? '$u (Me)' : u),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _assignedUser = val),
                        validator: (val) {
                          if (val == null || val.isEmpty) return 'Please assign to a user';
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Priority Selection
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Priority Level',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: ['Low', 'Medium', 'High'].map((p) {
                              final isSelected = _priority == p;
                              Color pColor;
                              switch (p) {
                                case 'High':
                                  pColor = AppColors.priorityHigh;
                                  break;
                                case 'Low':
                                  pColor = AppColors.priorityLow;
                                  break;
                                default:
                                  pColor = AppColors.priorityMedium;
                                  break;
                              }

                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: ChoiceChip(
                                    label: Center(
                                      child: Text(
                                        p,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: isSelected ? Colors.white : pColor,
                                        ),
                                      ),
                                    ),
                                    selected: isSelected,
                                    selectedColor: pColor,
                                    backgroundColor: isDark
                                        ? AppColors.darkCard
                                        : pColor.withOpacity(0.1),
                                    onSelected: (_) => setState(() => _priority = p),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Initial Status Selection
                      DropdownButtonFormField<String>(
                        value: _status,
                        decoration: const InputDecoration(
                          labelText: 'Initial Status',
                          prefixIcon: Icon(Icons.flag_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Pending', child: Text('Pending')),
                          DropdownMenuItem(value: 'Need More Info', child: Text('Need More Info')),
                          DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
                          DropdownMenuItem(value: 'Completed', child: Text('Completed')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _status = val);
                        },
                      ),
                      const SizedBox(height: 20),

                      // Attachments Section
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Attachments & Documents',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _isPickingFiles ? null : _pickAttachments,
                                icon: _isPickingFiles
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.attach_file, size: 16),
                                label: const Text('Attach Files', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_attachments.isNotEmpty)
                            AttachmentViewer(
                              attachments: _attachments,
                              isEditable: true,
                              onRemove: (att) {
                                setState(() => _attachments.remove(att));
                              },
                            )
                          else
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkCard : const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'No files attached (Optional)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Submit Button
                      ElevatedButton(
                        onPressed: callProvider.isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: callProvider.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Submit & Log Call',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
    );
  }
}
