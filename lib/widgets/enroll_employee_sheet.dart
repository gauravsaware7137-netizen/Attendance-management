import 'package:flutter/material.dart';
import '../models/employee.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';

void showEnrollEmployeeDialog(
  BuildContext context,
  AdminProvider provider, {
  Employee? employeeToEdit,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _EnrollEmployeeSheet(
      parentContext: context,
      provider: provider,
      employeeToEdit: employeeToEdit,
    ),
  );
}

class _EnrollEmployeeSheet extends StatefulWidget {
  final BuildContext parentContext;
  final AdminProvider provider;
  final Employee? employeeToEdit;

  const _EnrollEmployeeSheet({
    required this.parentContext,
    required this.provider,
    this.employeeToEdit,
  });

  @override
  State<_EnrollEmployeeSheet> createState() => _EnrollEmployeeSheetState();
}

class _EnrollEmployeeSheetState extends State<_EnrollEmployeeSheet> {
  late final bool _isEditing;
  late final String _defaultId;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _idCtrl;
  late final TextEditingController _departmentCtrl;
  late final TextEditingController _designationCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _salaryCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _shiftCtrl;
  late String _currentInitials;

  bool _isSubmitting = false;
  String? _errorMessage;
  late bool _showMoreDetails;

  @override
  void initState() {
    super.initState();
    final emp = widget.employeeToEdit;
    _isEditing = emp != null;
    _showMoreDetails = _isEditing;
    if (emp != null) {
      _defaultId = emp.employeeId;
      _nameCtrl = TextEditingController(text: emp.name);
      _idCtrl = TextEditingController(text: emp.employeeId);
      _departmentCtrl = TextEditingController(text: emp.department);
      _designationCtrl = TextEditingController(text: emp.designation);
      _phoneCtrl = TextEditingController(text: emp.phone);
      _salaryCtrl = TextEditingController(text: emp.salary > 0 ? emp.salary.toStringAsFixed(0) : '');
      _emailCtrl = TextEditingController(text: emp.email);
      _shiftCtrl = TextEditingController(text: emp.shift);
      _currentInitials = emp.avatarInitials;
    } else {
      _defaultId = 'EMP-${1001 + widget.provider.totalEmployeesCount}';
      _nameCtrl = TextEditingController();
      _idCtrl = TextEditingController(text: _defaultId);
      _departmentCtrl = TextEditingController(text: 'General');
      _designationCtrl = TextEditingController(text: 'Staff');
      _phoneCtrl = TextEditingController();
      _salaryCtrl = TextEditingController();
      _emailCtrl = TextEditingController();
      _shiftCtrl = TextEditingController(text: '09:00 AM - 05:30 PM');
      _currentInitials = 'EM';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _idCtrl.dispose();
    _departmentCtrl.dispose();
    _designationCtrl.dispose();
    _phoneCtrl.dispose();
    _salaryCtrl.dispose();
    _emailCtrl.dispose();
    _shiftCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMessage = 'Please enter staff name.');
      return;
    }

    final empId = _idCtrl.text.trim().isNotEmpty
        ? _idCtrl.text.trim()
        : _defaultId;

    final rawSalary = _salaryCtrl.text.trim();
    final parsedSalary = rawSalary.isNotEmpty ? (double.tryParse(rawSalary) ?? -1.0) : 0.0;
    if (parsedSalary < 0) {
      setState(() => _errorMessage = 'Please enter a valid positive salary amount.');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    final initials = _currentInitials.trim().isNotEmpty
        ? _currentInitials
        : Employee.computeInitials(name);

    final emp = Employee(
      id: _isEditing ? widget.employeeToEdit!.id : '',
      name: name,
      employeeId: empId,
      department: _departmentCtrl.text.trim().isEmpty
          ? 'General'
          : _departmentCtrl.text.trim(),
      designation: _designationCtrl.text.trim().isEmpty
          ? 'Staff'
          : _designationCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      shift: _shiftCtrl.text.trim().isEmpty
          ? '09:00 AM - 05:30 PM'
          : _shiftCtrl.text.trim(),
      salary: parsedSalary,
      avatarInitials: initials,
      createdAt: _isEditing
          ? widget.employeeToEdit!.createdAt
          : DateTime.now(),
    );

    try {
      if (_isEditing) {
        await widget.provider.updateEmployee(emp);
      } else {
        await widget.provider.enrollEmployee(emp);
      }

      if (mounted) {
        Navigator.pop(context);
      }

      if (widget.parentContext.mounted) {
        ScaffoldMessenger.of(widget.parentContext).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Employee "$name" updated successfully!'
                  : 'Employee "$name" ($empId) enrolled successfully!',
            ),
            backgroundColor: AppTheme.success,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'Failed to save: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle pill
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _isEditing
                                ? Icons.edit_note_rounded
                                : Icons.person_add_alt_1_rounded,
                            color: AppTheme.primaryBlue,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _isEditing ? 'Edit Staff Details' : 'Enroll New Employee',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22),
                    color: AppTheme.textMuted,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),

            // Scrollable Form
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Error message if validation fails
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppTheme.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppTheme.danger, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppTheme.danger,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Avatar & Initials Live Preview Card
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppTheme.primaryBlue,
                            child: Text(
                              _currentInitials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _nameCtrl.text.trim().isNotEmpty
                                      ? _nameCtrl.text.trim()
                                      : 'Staff Name',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'ID: ${_idCtrl.text.trim().isNotEmpty ? _idCtrl.text.trim() : _defaultId} • ${_shiftCtrl.text.trim()}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Full Name Field (Required)
                    const Text('Full Name *',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      onChanged: (text) {
                        setState(() {
                          _currentInitials = Employee.computeInitials(text);
                        });
                      },
                      decoration: const InputDecoration(
                        hintText: 'Enter staff name',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Phone Number Field (Optional)
                    const Text('Phone Number (Optional)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'Enter phone number',
                        prefixIcon: Icon(Icons.phone_outlined, size: 18),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Monthly Base Salary Field
                    const Text('Monthly Base Salary (₹)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _salaryCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.currency_rupee_rounded, size: 18),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Quick Toggle for Extra Details
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _showMoreDetails = !_showMoreDetails),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              _showMoreDetails ? Icons.expand_less_rounded : Icons.add_circle_outline_rounded,
                              size: 16,
                              color: AppTheme.primaryBlue,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _showMoreDetails
                                  ? 'Hide extra details'
                                  : 'Add Role, Department & Shift (Optional)',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_showMoreDetails) ...[
                      const SizedBox(height: 10),

                      // Employee ID Field
                      const Text('Employee ID',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                      const SizedBox(height: 5),
                      TextField(
                        controller: _idCtrl,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Enter employee ID',
                          prefixIcon: Icon(Icons.badge_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Department & Designation Row
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Department',
                                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                                const SizedBox(height: 5),
                                TextField(
                                  controller: _departmentCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    hintText: 'Enter department',
                                    prefixIcon: Icon(Icons.business_outlined, size: 18),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Designation',
                                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                                const SizedBox(height: 5),
                                TextField(
                                  controller: _designationCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    hintText: 'Enter designation / role',
                                    prefixIcon: Icon(Icons.work_outline_rounded, size: 18),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Email Address
                      const Text('Email Address',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                      const SizedBox(height: 5),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Work email address',
                          prefixIcon: Icon(Icons.email_outlined, size: 18),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Shift Schedule
                      const Text('Shift Schedule',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
                      const SizedBox(height: 5),
                      TextField(
                        controller: _shiftCtrl,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleSubmit(),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: '09:00 AM - 05:30 PM',
                          prefixIcon: Icon(Icons.schedule_rounded, size: 18),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),

            // Footer Submit Button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE2E8F0), width: 1.0),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    elevation: 1.5,
                    shadowColor: AppTheme.primary.withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Icon(
                          _isEditing
                              ? Icons.check_circle_outline_rounded
                              : Icons.person_add_rounded,
                          size: 19,
                        ),
                  label: Text(
                    _isSubmitting
                        ? 'SAVING...'
                        : (_isEditing ? 'UPDATE DETAILS' : 'ENROLL EMPLOYEE'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 0.3,
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _handleSubmit,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
