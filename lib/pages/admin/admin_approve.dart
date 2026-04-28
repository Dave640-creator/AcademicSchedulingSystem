import 'package:flutter/material.dart';
import '../../models/app_state.dart';
import '../../theme.dart';

class AdminApprove extends StatefulWidget {
  const AdminApprove({super.key});
  @override
  State<AdminApprove> createState() => _AdminApproveState();
}

class _AdminApproveState extends State<AdminApprove> {
  final state = AppState();

  Color _sc(String s) => s == 'Pending' ? kYellow    : s == 'Approved' ? kGreen    : kRed;
  Color _bg(String s) => s == 'Pending' ? kYellowLight : s == 'Approved' ? kGreenLight : kRedLight;

  // Syncs PendingAccount status → AppUser status so login is gated
  void _syncUserStatus(String email, String newStatus) {
    final idx = state.users.indexWhere((u) => u.email.toLowerCase() == email.toLowerCase());
    if (idx != -1) state.users[idx].status = newStatus;
  }

  void _confirmAction(String accountName, String action, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(children: [
          Icon(action == 'Approve' ? Icons.check_circle_outline : Icons.cancel_outlined,
              color: action == 'Approve' ? kGreen : kRed, size: 22),
          const SizedBox(width: 8),
          Text('${action} Account', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        content: Text(
          action == 'Approve'
            ? 'Are you sure you want to approve $accountName\'s account? They will be able to log in once approved.'
            : 'Are you sure you want to reject $accountName\'s account? They will not be allowed to log in.',
          style: const TextStyle(fontSize: 13, color: kGray700),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: action == 'Approve' ? kGreen : kRed),
            onPressed: () { Navigator.pop(context); onConfirm(); },
            child: Text(action == 'Approve' ? 'Yes, Approve' : 'Yes, Reject'),
          ),
        ],
      ),
    );
  }

  void _approve(dynamic account) {
    _confirmAction(account.name, 'Approve', () {
      setState(() => account.status = 'Approved');
      _syncUserStatus(account.email, 'Approved');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${account.name}\'s account has been approved.'),
        backgroundColor: kGreen, duration: const Duration(seconds: 2),
      ));
    });
  }

  void _reject(dynamic account) {
    _confirmAction(account.name, 'Reject', () {
      setState(() => account.status = 'Rejected');
      _syncUserStatus(account.email, 'Rejected');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${account.name}\'s account has been rejected.'),
        backgroundColor: kRed, duration: const Duration(seconds: 2),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final w        = MediaQuery.of(context).size.width;
    final isMobile = w < 600;
    final pending  = state.accounts.where((a) => a.status == 'Pending').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Approve Accounts', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGray900)),
            const Text('Review and approve pending user registrations', style: TextStyle(fontSize: 13, color: kGray500)),
          ])),
          if (pending > 0) Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: kYellowLight, borderRadius: BorderRadius.circular(20)),
            child: Text('$pending pending', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF854D0E))),
          ),
        ]),
        const SizedBox(height: 8),
        // No pending accounts message
        if (pending == 0)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kGreenBg, border: Border.all(color: const Color(0xFFBBF7D0)), borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [
              Icon(Icons.check_circle_outline, color: kGreen, size: 18), SizedBox(width: 8),
              Text('No pending accounts available.', style: TextStyle(fontSize: 13, color: kGreenDark)),
            ]),
          ),
        const SizedBox(height: 12),

        isMobile
          ? Column(children: state.accounts.map((a) => _mobileCard(a)).toList())
          : Container(
              decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(kGray50),
                  columns: ['Name', 'Email', 'Role', 'Date Submitted', 'Status', 'Actions']
                      .map((h) => DataColumn(label: Text(h, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kGray500)))).toList(),
                  rows: state.accounts.map((a) => DataRow(cells: [
                    DataCell(Text(a.name,         style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kGray900))),
                    DataCell(Text(a.email,         style: const TextStyle(fontSize: 12, color: kGray500))),
                    DataCell(Text(a.role,          style: const TextStyle(fontSize: 13, color: kGray700))),
                    DataCell(Text(a.dateSubmitted, style: const TextStyle(fontSize: 12, color: kGray500))),
                    DataCell(_badge(a.status)),
                    DataCell(a.status == 'Pending'
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          Tooltip(message: 'Reject', child: IconButton(
                            icon: Container(width: 26, height: 26, decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle), child: const Icon(Icons.close, color: kWhite, size: 14)),
                            onPressed: () => _reject(a),
                          )),
                          Tooltip(message: 'Approve', child: IconButton(
                            icon: Container(width: 26, height: 26, decoration: const BoxDecoration(color: kGreen, shape: BoxShape.circle), child: const Icon(Icons.check, color: kWhite, size: 14)),
                            onPressed: () => _approve(a),
                          )),
                        ])
                      : Text(a.status == 'Approved' ? 'Account approved successfully.' : 'Account rejected.', style: TextStyle(fontSize: 11, color: a.status == 'Approved' ? kGreenDark : kRed))),
                  ])).toList(),
                ),
              ),
            ),
      ]),
    );
  }

  Widget _mobileCard(a) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(a.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kGray900), overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        _badge(a.status),
      ]),
      const SizedBox(height: 4),
      Text(a.email, style: const TextStyle(fontSize: 12, color: kGray500)),
      const SizedBox(height: 4),
      Row(children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: a.role == 'Instructor' ? kYellowLight : kBlueLight, borderRadius: BorderRadius.circular(20)), child: Text(a.role, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: a.role == 'Instructor' ? const Color(0xFF854D0E) : kBlue))),
        const SizedBox(width: 8),
        Text('Submitted: ${a.dateSubmitted}', style: const TextStyle(fontSize: 11, color: kGray400)),
      ]),
      if (a.status == 'Pending') ...[
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)),
            onPressed: () => _reject(a),
            icon: const Icon(Icons.close, size: 15), label: const Text('Reject', style: TextStyle(fontSize: 13)),
          )),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton.icon(
            onPressed: () => _approve(a),
            icon: const Icon(Icons.check, size: 15), label: const Text('Approve', style: TextStyle(fontSize: 13)),
          )),
        ]),
      ] else ...[
        const SizedBox(height: 8),
        Text(
          a.status == 'Approved' ? '✓ Account approved successfully.' : '✗ Account rejected.',
          style: TextStyle(fontSize: 12, color: a.status == 'Approved' ? kGreenDark : kRed, fontWeight: FontWeight.w500),
        ),
      ],
    ]),
  );

  Widget _badge(String s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: _bg(s), borderRadius: BorderRadius.circular(20)),
    child: Text(s, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _sc(s))),
  );
}
