import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'debug_logger.dart';

class FloatingLog extends StatefulWidget {
  const FloatingLog({super.key});
  @override
  State<FloatingLog> createState() => _FloatingLogState();
}

class _FloatingLogState extends State<FloatingLog> {
  bool _isOpen = false;
  Offset _position = const Offset(16, 100);
  final logger = DebugLogger();
  String _filter = 'ALL';
  String _search = '';
  final _searchCtrl = TextEditingController();

  static const _categories = ['ALL', 'API', 'GAME', 'AUTH', 'ERR', 'SYS'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      // ---------- Draggable Button ----------
      Positioned(
        left: _position.dx,
        top: _position.dy,
        child: GestureDetector(
          onPanUpdate: (d) => setState(() => _position += d.delta),
          onTap: () {
            setState(() => _isOpen = !_isOpen);
            if (_isOpen) logger.markRead();
          },
          child: ValueListenableBuilder<int>(
            valueListenable: logger.unreadNotifier,
            builder: (_, unread, __) => Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _isOpen
                    ? Colors.black87
                    : (unread > 0 ? Colors.red : const Color(0xFFFF5E3A)),
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(color: Colors.black45, blurRadius: 8)
                ],
              ),
              child: Stack(children: [
                Icon(_isOpen ? Icons.close : Icons.bug_report,
                    color: Colors.white, size: 24),
                if (unread > 0 && !_isOpen)
                  Positioned(
                    right: -6, top: -6,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text('$unread',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),

      // ---------- Panel ----------
      if (_isOpen)
        Positioned.fill(
          child: Container(
            color: Colors.black.withOpacity(0.92),
            padding: const EdgeInsets.only(top: 60, left: 6, right: 6, bottom: 6),
            child: Column(children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: const BoxDecoration(
                  color: Color(0xFFFF5E3A),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                ),
                child: Row(children: [
                  const Icon(Icons.terminal, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text('Debug Log',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ),
                  _hdrBtn('Copy', Icons.copy, () async {
                    await Clipboard.setData(
                        ClipboardData(text: logger.getAll(category: _filter)));
                    _snack('📋 Log disalin ke clipboard');
                  }),
                  const SizedBox(width: 6),
                  _hdrBtn('Export', Icons.share, () async {
                    await Clipboard.setData(
                        ClipboardData(text: logger.getExport()));
                    _snack('📋 Full export disalin! Paste ke notepad/chat');
                  }),
                  const SizedBox(width: 6),
                  _hdrBtn('Clear', Icons.delete_sweep, () {
                    logger.clear();
                    setState(() {});
                  }),
                ]),
              ),

              // Search
              Container(
                color: const Color(0xFF1E1E1E),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: TextField(
                  controller: _searchCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Cari log...',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    prefixIcon: const Icon(Icons.search,
                        color: Colors.white54, size: 18),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide.none),
                    filled: true,
                    fillColor: Colors.black26,
                  ),
                  onChanged: (v) => setState(() => _search = v.toLowerCase()),
                ),
              ),

              // Filter chips
              Container(
                color: const Color(0xFF1E1E1E),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((c) {
                      final active = _filter == c;
                      final count = c == 'ALL'
                          ? logger.getLogs().length
                          : logger.getLogs(category: c).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = c),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFFFF5E3A)
                                  : Colors.white12,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('$c ($count)',
                                style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : Colors.white70,
                                    fontSize: 11,
                                    fontWeight: active
                                        ? FontWeight.bold
                                        : FontWeight.normal)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // Log list
              Expanded(
                child: ValueListenableBuilder<int>(
                  valueListenable: logger.notifier,
                  builder: (_, __, ___) {
                    final logs = logger.getLogs(category: _filter).where((l) {
                      if (_search.isEmpty) return true;
                      return l.message.toLowerCase().contains(_search) ||
                          l.category.toLowerCase().contains(_search);
                    }).toList();
                    if (logs.isEmpty) {
                      return const Center(
                        child: Text('Belum ada log',
                            style: TextStyle(color: Colors.white54)),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: logs.length,
                      itemBuilder: (ctx, i) {
                        final log = logs[logs.length - 1 - i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: GestureDetector(
                            onLongPress: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: log.toText()));
                              _snack('📋 Baris log disalin');
                            },
                            child: SelectableText(
                              log.toText(),
                              style: TextStyle(
                                  color: log.color,
                                  fontSize: 10,
                                  fontFamily: 'monospace',
                                  height: 1.4),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
    ]);
  }

  Widget _hdrBtn(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
            color: Colors.white24, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                  color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF1E1E1E),
    ));
  }
}
