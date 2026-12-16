import 'dart:convert';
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

  LogCategory? _categoryFilter;
  LogSeverity? _severityFilter;
  String _search = '';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      // ===== Draggable Button =====
      Positioned(
        left: _position.dx, top: _position.dy,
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
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8)],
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
                          style: const TextStyle(color: Colors.white,
                              fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),

      // ===== Panel =====
      if (_isOpen)
        Positioned.fill(
          child: Container(
            color: Colors.black.withOpacity(0.92),
            padding: const EdgeInsets.only(top: 60, left: 6, right: 6, bottom: 6),
            child: Column(children: [
              _header(),
              _searchBar(),
              _categoryChips(),
              _severityChips(),
              Expanded(child: _logList()),
            ]),
          ),
        ),
    ]);
  }

  Widget _header() {
    return Container(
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
              style: TextStyle(color: Colors.white,
                  fontWeight: FontWeight.bold, fontSize: 14)),
        ),
        _hdrBtn('Copy', Icons.copy, () async {
          await Clipboard.setData(ClipboardData(
              text: logger.getAll(
                  category: _categoryFilter, minSeverity: _severityFilter)));
          _snack('📋 Log tersalin');
        }),
        const SizedBox(width: 4),
        _hdrBtn('Txt', Icons.file_download, () async {
          await Clipboard.setData(ClipboardData(text: logger.getExport()));
          _snack('📋 Full export tersalin (paste ke notepad)');
        }),
        const SizedBox(width: 4),
        _hdrBtn('JSON', Icons.data_object, () async {
          await Clipboard.setData(
              ClipboardData(text: logger.getExport(json: true)));
          _snack('📋 JSON export tersalin');
        }),
        const SizedBox(width: 4),
        _hdrBtn('Clear', Icons.delete_sweep, () {
          logger.clear();
          setState(() {});
        }),
      ]),
    );
  }

  Widget _searchBar() {
    return Container(
      color: const Color(0xFF1E1E1E),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: TextField(
        controller: _searchCtrl,
        style: const TextStyle(color: Colors.white, fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Cari log...',
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
          prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 18),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 6),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none),
          filled: true, fillColor: Colors.black26,
        ),
        onChanged: (v) => setState(() => _search = v.toLowerCase()),
      ),
    );
  }

  Widget _categoryChips() {
    return Container(
      color: const Color(0xFF1E1E1E),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          _chip('ALL', _categoryFilter == null,
              () => setState(() => _categoryFilter = null),
              logger.getEntries().length),
          ...LogCategory.values.map((c) {
            final count = logger.getEntries(category: c).length;
            if (count == 0) return const SizedBox.shrink();
            return _chip(c.name.toUpperCase(), _categoryFilter == c,
                () => setState(() => _categoryFilter = c), count);
          }),
        ]),
      ),
    );
  }

  Widget _severityChips() {
    return Container(
      color: const Color(0xFF1E1E1E),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          _chip('ALL', _severityFilter == null,
              () => setState(() => _severityFilter = null),
              logger.getEntries().length),
          ...LogSeverity.values.reversed.map((s) {
            final count = logger.getEntries(minSeverity: s).length;
            if (count == 0) return const SizedBox.shrink();
            return _chip(s.name.toUpperCase(), _severityFilter == s,
                () => setState(() => _severityFilter = s), count);
          }),
        ]),
      ),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap, int count) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFF5E3A) : Colors.white12,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$label ($count)',
              style: TextStyle(
                  color: active ? Colors.white : Colors.white70,
                  fontSize: 10,
                  fontWeight: active ? FontWeight.bold : FontWeight.normal)),
        ),
      ),
    );
  }

  Widget _logList() {
    return ValueListenableBuilder<int>(
      valueListenable: logger.notifier,
      builder: (_, __, ___) {
        final logs = logger.getEntries(
          category: _categoryFilter,
          minSeverity: _severityFilter,
          search: _search,
        );
        if (logs.isEmpty) {
          return const Center(
              child: Text('Belum ada log',
                  style: TextStyle(color: Colors.white54)));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: logs.length,
          itemBuilder: (ctx, i) {
            final log = logs[logs.length - 1 - i];
            return _logRow(log);
          },
        );
      },
    );
  }

  Widget _logRow(LogEntry log) {
    return GestureDetector(
      onTap: () => _showDetail(log),
      onLongPress: () async {
        await Clipboard.setData(ClipboardData(text: log.toText()));
        _snack('📋 Baris log disalin');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: log.severity.index >= LogSeverity.error.index
              ? Colors.red.withOpacity(0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              log.toShort(),
              style: TextStyle(
                  color: log.color,
                  fontSize: 11,
                  fontFamily: 'monospace',
                  fontWeight: log.severity.index >= LogSeverity.error.index
                      ? FontWeight.bold
                      : FontWeight.normal),
            ),
            if (log.message.isNotEmpty && log.message != log.title)
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 2),
                child: SelectableText(
                  log.message.length > 120
                      ? log.message.substring(0, 120) + '…'
                      : log.message,
                  style: TextStyle(color: log.color.withOpacity(0.7),
                      fontSize: 10, fontFamily: 'monospace'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showDetail(LogEntry log) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF1E1E1E),
        child: Container(
          constraints: const BoxConstraints(maxHeight: 500, maxWidth: 500),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.info_outline, color: log.color, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(log.title,
                      style: TextStyle(color: log.color,
                          fontSize: 14, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
                  onPressed: () async {
                    await Clipboard.setData(
                        ClipboardData(text: log.toText()));
                    Navigator.pop(ctx);
                    _snack('📋 Detail disalin');
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ]),
              const Divider(color: Colors.white24),
              SingleChildScrollView(
                child: SelectableText(
                  _prettyDetail(log),
                  style: const TextStyle(color: Colors.white,
                      fontSize: 11, fontFamily: 'monospace', height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _prettyDetail(LogEntry l) {
    final buf = StringBuffer();
    buf.writeln('ID       : ${l.id}');
    buf.writeln('Time     : ${l.timestamp.toIso8601String()}');
    buf.writeln('Severity : ${l.severity.name.toUpperCase()}');
    buf.writeln('Category : ${l.category.name.toUpperCase()}');
    buf.writeln('Title    : ${l.title}');
    if (l.duration != null) buf.writeln('Duration : ${l.duration!.inMilliseconds}ms');
    buf.writeln('Message  : ${l.message}');
    if (l.context != null && l.context!.isNotEmpty) {
      buf.writeln();
      buf.writeln('Context:');
      buf.writeln(const JsonEncoder.withIndent('  ')
          .convert(l.context));
    }
    if (l.stackTrace != null && l.stackTrace!.isNotEmpty) {
      buf.writeln();
      buf.writeln('Stack trace:');
      buf.writeln(l.stackTrace);
    }
    return buf.toString();
  }

  Widget _hdrBtn(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        decoration: BoxDecoration(color: Colors.white24,
            borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 2),
          Text(label,
              style: const TextStyle(color: Colors.white,
                  fontSize: 9, fontWeight: FontWeight.bold)),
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
