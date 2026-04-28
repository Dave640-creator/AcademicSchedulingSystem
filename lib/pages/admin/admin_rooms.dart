import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/app_models.dart';
import '../../models/app_state.dart';
import '../../theme.dart';

class AdminRooms extends StatefulWidget {
  const AdminRooms({super.key});
  @override
  State<AdminRooms> createState() => _AdminRoomsState();
}

class _AdminRoomsState extends State<AdminRooms> {
  final _s = AppState();
  bool _showArchived = false;

  void _delete(int id) => showDialog(context: context, builder: (_) => AlertDialog(
    title: const Text('Delete Room', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
    content: const Text('Permanently remove this room? This cannot be undone.'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: kRed),
        onPressed: () { _s.rooms.removeWhere((r) => r.id == id); Navigator.pop(context); setState(() {}); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room deleted successfully.'), backgroundColor: kGray700)); },
        child: const Text('Delete')),
    ],
  ));

  void _confirmArchive(int id) {
    final room = _s.rooms.firstWhere((r) => r.id == id);
    // A2: Check if room is assigned to active schedules
    final linked = _s.schedules.where((s) => !s.isArchived && s.room == room.name).isNotEmpty;
    if (linked) {
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('Room Assigned to Active Schedules', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: const Text('This room is currently assigned to active schedules. Archiving it may affect schedule availability. Do you want to proceed?', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: kGray700), onPressed: () { Navigator.pop(context); _archive(id); }, child: const Text('Proceed')),
        ],
      ));
    } else {
      showDialog(context: context, builder: (_) => AlertDialog(
        title: const Text('Archive Room', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to archive this room?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () { Navigator.pop(context); _archive(id); }, child: const Text('Confirm')),
        ],
      ));
    }
  }

  void _archive(int id)   { final i = _s.rooms.indexWhere((r) => r.id == id); if (i != -1) { _s.rooms[i].isArchived = true; setState(() {}); } ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room archived successfully.'), backgroundColor: kGray700, duration: Duration(seconds: 2))); }
  void _unarchive(int id) { final i = _s.rooms.indexWhere((r) => r.id == id); if (i != -1) { _s.rooms[i].isArchived = false; setState(() {}); } }

  void _showModal({Room? editing}) {
    final nc  = TextEditingController(text: editing?.name ?? '');
    final cc  = TextEditingController(text: editing?.capacity.toString() ?? '');
    String roomType = editing?.type ?? 'Lecture Room';
    String status   = editing?.status ?? 'Available';
    final isEdit    = editing != null;
    String? nameErr, capErr;

    showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => AlertDialog(
      title: Text(isEdit ? 'Edit Room' : 'Add Room', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Room Name
        _fieldLabel('Room Name *'),
        TextField(
          controller: nc,
          decoration: InputDecoration(
            hintText: 'e.g. Room 310',
            errorText: nameErr,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kGray300)),
          ),
          onChanged: (_) => setS(() => nameErr = null),
        ),
        const SizedBox(height: 12),
        // Capacity
        _fieldLabel('Capacity *'),
        TextField(
          controller: cc,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: 'e.g. 40',
            errorText: capErr,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kGray300)),
          ),
          onChanged: (_) => setS(() => capErr = null),
        ),
        const SizedBox(height: 12),
        // Room Type
        _fieldLabel('Room Type *'),
        _dd('', roomType, ['Lecture Room','Laboratory','Conference Room','Computer Lab','Multi-Purpose'], (v) => setS(() => roomType = v!)),
        const SizedBox(height: 12),
        // Status (Edit only)
        if (isEdit) ...[
          _fieldLabel('Status'),
          _dd('', status, ['Available','Occupied','Maintenance'], (v) => setS(() => status = v!)),
        ],
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        ElevatedButton(onPressed: () {
          bool valid = true;
          // A1: Missing fields
          if (nc.text.trim().isEmpty) { setS(() => nameErr = 'Room name is required.'); valid = false; }
          if (cc.text.trim().isEmpty) { setS(() => capErr  = 'Capacity is required.'); valid = false; }
          if (!valid) return;
          // A3: Invalid capacity
          final cap = int.tryParse(cc.text.trim());
          if (cap == null || cap <= 0) { setS(() => capErr = 'Please enter a valid positive number.'); return; }
          // A2: Duplicate room name
          final existingNames = _s.rooms.where((r) => r.id != (editing?.id ?? -1)).map((r) => r.name.toLowerCase()).toList();
          if (existingNames.contains(nc.text.trim().toLowerCase())) { setS(() => nameErr = 'Room name already exists. Please use a different name.'); return; }

          if (isEdit) {
            final i = _s.rooms.indexWhere((r) => r.id == editing!.id);
            if (i != -1) { _s.rooms[i].name = nc.text.trim(); _s.rooms[i].capacity = cap; _s.rooms[i].type = roomType; _s.rooms[i].status = status; }
          } else {
            _s.rooms.add(Room(id: _s.nextRoomId++, name: nc.text.trim(), capacity: cap, status: 'Available', type: roomType));
          }
          Navigator.pop(ctx); setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isEdit ? 'Room updated successfully.' : 'Room added successfully.'), backgroundColor: kGreen, duration: const Duration(seconds: 2)));
        }, child: Text(isEdit ? 'Update' : 'Add Room')),
      ],
    )));
  }

  Widget _fieldLabel(String t) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kGray700)));

  Widget _dd(String label, String val, List<String> items, ValueChanged<String?> cb) =>
    Container(decoration: BoxDecoration(border: Border.all(color: kGray300), borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButton<String>(value: val, isExpanded: true, underline: const SizedBox(), items: items.map((i) => DropdownMenuItem(value: i, child: Text(i, style: const TextStyle(fontSize: 13)))).toList(), onChanged: cb));

  @override
  Widget build(BuildContext context) {
    final w        = MediaQuery.of(context).size.width;
    final isMobile = w < 640;
    final active   = _s.rooms.where((r) => !r.isArchived).toList();
    final archived = _s.rooms.where((r) => r.isArchived).toList();
    final display  = _showArchived ? archived : active;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Room Management', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kGray900)),
            Text('Manage classroom and facility availability', style: TextStyle(fontSize: 13, color: kGray500)),
          ]),
          Row(mainAxisSize: MainAxisSize.min, children: [
            TextButton.icon(onPressed: () => setState(() => _showArchived = !_showArchived), icon: Icon(_showArchived ? Icons.visibility_off : Icons.archive_outlined, size: 16), label: Text(_showArchived ? 'Active' : 'Archived')),
            const SizedBox(width: 6),
            ElevatedButton.icon(onPressed: () => _showModal(), icon: const Icon(Icons.add, size: 16), label: const Text('Add Room')),
          ]),
        ]),
        const SizedBox(height: 16),

        GridView.count(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: isMobile ? 2 : 4, mainAxisSpacing: 10, crossAxisSpacing: 10,
          childAspectRatio: isMobile ? 1.8 : 2.2,
          children: [
            _stat('Total',       '${active.length}',                                          kGray900),
            _stat('Available',   '${active.where((r) => r.status == "Available").length}',    kGreen),
            _stat('Occupied',    '${active.where((r) => r.status == "Occupied").length}',     kBlue),
            _stat('Maintenance', '${active.where((r) => r.status == "Maintenance").length}',  kRed),
          ],
        ),
        const SizedBox(height: 16),

        if (_showArchived)
          Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: kGray100, borderRadius: BorderRadius.circular(8)),
            child: const Row(children: [Icon(Icons.archive_outlined, size: 16, color: kGray500), SizedBox(width: 8), Text('Showing archived rooms', style: TextStyle(fontSize: 13, color: kGray500))])),

        if (display.isEmpty)
          Container(padding: const EdgeInsets.all(24), alignment: Alignment.center,
            decoration: BoxDecoration(color: kGray50, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
            child: Text(_showArchived ? 'No archived rooms.' : 'No rooms available.', style: const TextStyle(fontSize: 13, color: kGray500))),

        isMobile
          ? Column(children: display.map(_mobileCard).toList())
          : Container(
              decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(kGray50),
                  columns: ['Room','Type','Capacity','Status','Actions']
                      .map((h) => DataColumn(label: Text(h, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kGray500)))).toList(),
                  rows: display.map((r) => DataRow(cells: [
                    DataCell(Text(r.name,     style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kGray900))),
                    DataCell(Text(r.type,     style: const TextStyle(fontSize: 12, color: kGray500))),
                    DataCell(Text('${r.capacity}', style: const TextStyle(fontSize: 13, color: kGray700))),
                    DataCell(_statusBadge(r.status)),
                    DataCell(Row(mainAxisSize: MainAxisSize.min, children: _showArchived ? [
                      Tooltip(message: 'Restore', child: IconButton(icon: const Icon(Icons.unarchive_outlined, size: 18, color: kGreen), onPressed: () { _unarchive(r.id); setState(() {}); })),
                      Tooltip(message: 'Delete',  child: IconButton(icon: const Icon(Icons.delete_outline,    size: 18, color: kRed),   onPressed: () => _delete(r.id))),
                    ] : [
                      Tooltip(message: 'Edit',    child: IconButton(icon: const Icon(Icons.edit_outlined,    size: 18, color: kBlue),    onPressed: () => _showModal(editing: r))),
                      Tooltip(message: 'Archive', child: IconButton(icon: const Icon(Icons.archive_outlined, size: 18, color: kGray500), onPressed: () => _confirmArchive(r.id))),
                      Tooltip(message: 'Delete',  child: IconButton(icon: const Icon(Icons.delete_outline,   size: 18, color: kRed),     onPressed: () => _delete(r.id))),
                    ])),
                  ])).toList(),
                ),
              ),
            ),
      ]),
    );
  }

  Widget _mobileCard(Room r) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(r.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kGray900))),
        _statusBadge(r.status),
      ]),
      const SizedBox(height: 4),
      Text('${r.type}  •  Capacity: ${r.capacity}', style: const TextStyle(fontSize: 12, color: kGray500)),
      const SizedBox(height: 10),
      Row(children: _showArchived ? [
        Expanded(child: ElevatedButton.icon(onPressed: () { _unarchive(r.id); setState(() {}); }, icon: const Icon(Icons.unarchive_outlined, size: 14), label: const Text('Restore', style: TextStyle(fontSize: 12)))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: () => _delete(r.id), icon: const Icon(Icons.delete_outline, size: 14), label: const Text('Delete', style: TextStyle(fontSize: 12)), style: OutlinedButton.styleFrom(foregroundColor: kRed, side: const BorderSide(color: kRed)))),
      ] : [
        Expanded(child: OutlinedButton.icon(onPressed: () => _confirmArchive(r.id), icon: const Icon(Icons.archive_outlined, size: 14), label: const Text('Archive', style: TextStyle(fontSize: 12)), style: OutlinedButton.styleFrom(foregroundColor: kGray500))),
        const SizedBox(width: 8),
        Expanded(child: ElevatedButton.icon(onPressed: () => _showModal(editing: r), icon: const Icon(Icons.edit_outlined, size: 14), label: const Text('Edit', style: TextStyle(fontSize: 12)))),
      ]),
    ]),
  );

  Widget _statusBadge(String s) {
    Color bg = s == 'Available' ? kGreenLight : s == 'Occupied' ? kBlueLight : kRedLight;
    Color fg = s == 'Available' ? kGreenDark  : s == 'Occupied' ? kBlue      : kRed;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)), child: Text(s, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)));
  }

  Widget _stat(String l, String v, Color c) => Container(
    decoration: BoxDecoration(color: kWhite, borderRadius: BorderRadius.circular(10), border: Border.all(color: kGray200)),
    padding: const EdgeInsets.all(12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(v, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: c)),
      Text(l, style: const TextStyle(fontSize: 11, color: kGray500)),
    ]),
  );
}
