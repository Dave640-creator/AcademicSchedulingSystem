import 'package:flutter/material.dart';
import '../../models/app_models.dart';
import '../../models/app_state.dart';
import '../../theme.dart';

class AdminInstructors extends StatefulWidget {
  const AdminInstructors({super.key});
  @override
  State<AdminInstructors> createState() => _AdminInstructorsState();
}

class _AdminInstructorsState extends State<AdminInstructors> {
  final _s = AppState();
  bool _showArchived = false;

  void _confirmDelete(int id) {
    final instr = _s.instructors.firstWhere((i) => i.id == id);
    final hasSchedules = _s.schedules.any((s) => !s.isArchived && s.instructor == instr.name);
    if (hasSchedules) {
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('Instructor Has Assigned Schedules', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: const Text('This instructor is currently assigned to active schedules. Deleting may affect schedule data. Do you want to proceed?', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: kRed), onPressed: () { Navigator.pop(context); _delete(id); }, child: const Text('Proceed')),
        ],
      ));
    } else {
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('Delete Instructor', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to permanently remove this instructor?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: kRed), onPressed: () { Navigator.pop(context); _delete(id); }, child: const Text('Delete')),
        ],
      ));
    }
  }

  void _delete(int id) { _s.instructors.removeWhere((i) => i.id == id); setState(() {}); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Instructor deleted successfully.'), backgroundColor: kGray700, duration: Duration(seconds: 2))); }

  void _confirmArchive(int id) {
    final instr = _s.instructors.firstWhere((i) => i.id == id);
    if (instr.status == 'Archived') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This instructor is already archived.'), backgroundColor: kGray700));
      return;
    }
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Archive Instructor', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      content: const Text('Are you sure you want to archive this instructor? They will be excluded from active scheduling.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () { Navigator.pop(context); _archive(id); }, child: const Text('Confirm')),
      ],
    ));
  }

  void _archive(int id)  { final i = _s.instructors.indexWhere((x) => x.id == id); if (i != -1) { _s.instructors[i].status = 'Archived'; setState(() {}); } ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Instructor archived successfully.'), backgroundColor: kGray700, duration: Duration(seconds: 2))); }
  void _restore(int id)  { final i = _s.instructors.indexWhere((x) => x.id == id); if (i != -1) { _s.instructors[i].status = 'Active'; setState(() {}); } }

  void _showModal({Instructor? editing}) {
    final nc  = TextEditingController(text: editing?.name       ?? '');
    final ec  = TextEditingController(text: editing?.email      ?? '');
    final pc  = TextEditingController(text: editing?.phone      ?? '');
    final dc  = TextEditingController(text: editing?.department ?? ''); // TextField for department
    String status = (editing?.status == 'Archived') ? 'Active' : (editing?.status ?? 'Active');
    final isEdit  = editing != null;
    String? nameErr, emailErr, deptErr;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: Text(isEdit ? 'Edit Instructor' : 'Add Instructor', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _lbl('Full Name *'),
        _tf(nc, 'e.g. Dr. Juan Dela Cruz', err: nameErr, onChange: () => setS(() => nameErr = null)),
        const SizedBox(height: 10),
        _lbl('Email Address *'),
        _tf(ec, 'e.g. instructor@tcgc.edu', type: TextInputType.emailAddress, err: emailErr, onChange: () => setS(() => emailErr = null)),
        const SizedBox(height: 10),
        _lbl('Phone Number'),
        _tf(pc, 'e.g. +63 917 000 0000', type: TextInputType.phone),
        const SizedBox(height: 10),
        _lbl('Department *'),
        // Use TextField per use case (not restricted dropdown)
        TextField(
          controller: dc,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'e.g. Computer Science',
            errorText: deptErr,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kGray300)),
          ),
          onChanged: (_) => setS(() => deptErr = null),
        ),
        const SizedBox(height: 10),
        _lbl('Status'),
        _dd(status, ['Active','Inactive'], (v) => setS(() => status = v!)),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ElevatedButton(onPressed: () {
          bool valid = true;
          if (nc.text.trim().isEmpty) { setS(() => nameErr  = 'Name is required.');       valid = false; }
          if (ec.text.trim().isEmpty) { setS(() => emailErr = 'Email is required.');      valid = false; }
          if (dc.text.trim().isEmpty) { setS(() => deptErr  = 'Department is required.'); valid = false; }
          if (!valid) return;

          // A2: Duplicate email check
          final existingEmails = _s.instructors
            .where((i) => i.id != (editing?.id ?? -1))
            .map((i) => i.email.toLowerCase()).toList();
          if (existingEmails.contains(ec.text.trim().toLowerCase())) {
            setS(() => emailErr = 'This instructor already exists.');
            return;
          }

          if (isEdit) {
            final i = _s.instructors.indexWhere((x) => x.id == editing!.id);
            if (i != -1) { _s.instructors[i].name = nc.text.trim(); _s.instructors[i].email = ec.text.trim(); _s.instructors[i].phone = pc.text.trim(); _s.instructors[i].department = dc.text.trim(); _s.instructors[i].status = status; }
          } else {
            _s.instructors.add(Instructor(id: _s.nextInstructorId++, name: nc.text.trim(), email: ec.text.trim(), phone: pc.text.trim(), department: dc.text.trim(), subjects: 0, status: status));
          }
          Navigator.pop(ctx); setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Instructor updated successfully.' : 'Instructor added successfully.'), backgroundColor: kGreen, duration: const Duration(seconds: 2)));
        }, child: Text(isEdit ? 'Update' : 'Save')),
      ],
    )));
  }

  Widget _lbl(String t) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kGray700)));
  Widget _tf(TextEditingController c, String hint, {TextInputType? type, String? err, VoidCallback? onChange}) =>
    TextField(controller: c, style: const TextStyle(fontSize: 13), keyboardType: type, onChanged: onChange != null ? (_) => onChange() : null,
      decoration: InputDecoration(hintText: hint, errorText: err, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kGray300))));
  Widget _dd(String val, List<String> items, ValueChanged<String?> cb) =>
    Container(decoration: BoxDecoration(border: Border.all(color: kGray300), borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButton<String>(value: val, isExpanded: true, underline: const SizedBox(), items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 13)))).toList(), onChanged: cb));

  @override
  Widget build(BuildContext context) {
    final w        = MediaQuery.of(context).size.width;
    final isMobile = w < 640;
    final active   = _s.instructors.where((i) => i.status != 'Archived').toList();
    final archived = _s.instructors.where((i) => i.status == 'Archived').toList();
    final display  = _showArchived ? archived : active;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Instructor Management', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGray900)),
            Text('Manage instructor profiles and assignments', style: TextStyle(fontSize: 13, color: kGray500)),
          ]),
          Row(mainAxisSize: MainAxisSize.min, children: [
            TextButton.icon(onPressed: () => setState(() => _showArchived = !_showArchived), icon: Icon(_showArchived ? Icons.visibility_off : Icons.archive_outlined, size: 16), label: Text(_showArchived ? 'Active' : 'Archived')),
            const SizedBox(width: 6),
            ElevatedButton.icon(onPressed: () => _showModal(), icon: const Icon(Icons.add, size: 16), label: const Text('Add Instructor')),
          ]),
        ]),
        const SizedBox(height: 16),

        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: isMobile ? 2 : 4, mainAxisSpacing: 10, crossAxisSpacing: 10,
          childAspectRatio: isMobile ? 1.8 : 2.2,
          children: [
            _stat('Total',    '${active.length}',                                           kGray900),
            _stat('Active',   '${active.where((i) => i.status == "Active").length}',        kGreen),
            _stat('Inactive', '${active.where((i) => i.status == "Inactive").length}',      kYellow),
            _stat('Archived', '${archived.length}',                                         kGray500),
          ],
        ),
        const SizedBox(height: 16),

        if (_showArchived) _banner('Showing archived instructors'),

        if (display.isEmpty)
          Container(padding: const EdgeInsets.all(24), alignment: Alignment.center,
            decoration: BoxDecoration(color: kGray50, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
            child: Text(_showArchived ? 'No archived instructors.' : 'No instructors found.', style: const TextStyle(fontSize: 13, color: kGray500))),

        isMobile
          ? Column(children: display.map((i) => _mobileCard(i)).toList())
          : Container(
              decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
              child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(
                headingRowColor: WidgetStateProperty.all(kGray50),
                columns: ['Name','Contact','Department','Subjects','Status','Actions']
                    .map((h) => DataColumn(label: Text(h, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kGray500)))).toList(),
                rows: display.map((i) => DataRow(cells: [
                  DataCell(Text(i.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: kGray900))),
                  DataCell(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(i.email, style: const TextStyle(fontSize: 12, color: kGray500)), Text(i.phone, style: const TextStyle(fontSize: 11, color: kGray400))])),
                  DataCell(Text(i.department, style: const TextStyle(fontSize: 12, color: kGray500))),
                  DataCell(Text('${i.subjects}', style: const TextStyle(fontSize: 13, color: kGray900))),
                  DataCell(_badge(i.status)),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: _showArchived ? [
                    Tooltip(message: 'Restore', child: IconButton(icon: const Icon(Icons.unarchive_outlined, size: 18, color: kGreen), onPressed: () => _restore(i.id))),
                    Tooltip(message: 'Delete',  child: IconButton(icon: const Icon(Icons.delete_outline,    size: 18, color: kRed),   onPressed: () => _confirmDelete(i.id))),
                  ] : [
                    Tooltip(message: 'Edit',    child: IconButton(icon: const Icon(Icons.edit_outlined,     size: 18, color: kBlue),    onPressed: () => _showModal(editing: i))),
                    Tooltip(message: 'Archive', child: IconButton(icon: const Icon(Icons.archive_outlined,  size: 18, color: kGray500), onPressed: () => _confirmArchive(i.id))),
                    Tooltip(message: 'Delete',  child: IconButton(icon: const Icon(Icons.delete_outline,    size: 18, color: kRed),     onPressed: () => _confirmDelete(i.id))),
                  ])),
                ])).toList(),
              )),
            ),
      ]),
    );
  }

  Widget _mobileCard(Instructor i) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(backgroundColor: kBlueLight, child: Text(i.name.isNotEmpty ? i.name[0] : '?', style: const TextStyle(color: kBlue, fontWeight: FontWeight.w700))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(i.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kGray900), overflow: TextOverflow.ellipsis),
          Text(i.department, style: const TextStyle(fontSize: 11, color: kGray500)),
        ])),
        _badge(i.status),
      ]),
      const SizedBox(height: 6),
      Text(i.email, style: const TextStyle(fontSize: 12, color: kGray500)),
      if (i.phone.isNotEmpty) Text(i.phone, style: const TextStyle(fontSize: 11, color: kGray400)),
      const SizedBox(height: 10),
      Row(children: _showArchived ? [
        Expanded(child: ElevatedButton.icon(onPressed: () => _restore(i.id), icon: const Icon(Icons.unarchive_outlined, size: 14), label: const Text('Restore', style: TextStyle(fontSize: 12)))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: () => _confirmDelete(i.id), icon: const Icon(Icons.delete_outline, size: 14), label: const Text('Delete', style: TextStyle(fontSize: 12)), style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)))),
      ] : [
        Expanded(child: OutlinedButton.icon(onPressed: () => _confirmArchive(i.id), icon: const Icon(Icons.archive_outlined, size: 14), label: const Text('Archive', style: TextStyle(fontSize: 12)), style: OutlinedButton.styleFrom(foregroundColor: kGray500))),
        const SizedBox(width: 8),
        Expanded(child: ElevatedButton.icon(onPressed: () => _showModal(editing: i), icon: const Icon(Icons.edit_outlined, size: 14), label: const Text('Edit', style: TextStyle(fontSize: 12)))),
      ]),
    ]),
  );

  Widget _badge(String s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: s == 'Active' ? kGreenLight : s == 'Inactive' ? kYellowLight : kGray100, borderRadius: BorderRadius.circular(20)),
    child: Text(s, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: s == 'Active' ? kGreenDark : s == 'Inactive' ? kYellow : kGray700)),
  );

  Widget _stat(String l, String v, Color c) => Container(
    decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
    padding: const EdgeInsets.all(12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(v, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c)),
      Text(l, style: const TextStyle(fontSize: 11, color: kGray500)),
    ]),
  );

  Widget _banner(String msg) => Container(
    margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: kGray100, borderRadius: BorderRadius.circular(8)),
    child: Row(children: [const Icon(Icons.archive_outlined, size: 16, color: kGray500), const SizedBox(width: 8), Text(msg, style: const TextStyle(fontSize: 13, color: kGray500))]),
  );
}
