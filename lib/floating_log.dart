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

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Tombol Melayang
        Positioned(
          left: _position.dx,
          top: _position.dy,
          child: GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _position += details.delta;
              });
            },
            onTap: () {
              setState(() => _isOpen = !_isOpen);
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _isOpen ? Colors.black87 : const Color(0xFFFF5E3A),
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 8)],
              ),
              child: Icon(
                _isOpen ? Icons.close : Icons.bug_report,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
        
        // Panel Log
        if (_isOpen)
          Positioned(
            left: 16,
            right: 16,
            top: 100,
            height: 400,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFF5E3A), width: 2),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20)],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF5E3A),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.terminal, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        const Text('Logcat (Debug)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: logger.getAll()));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('📋 Log berhasil dicopy!'),
                                backgroundColor: Color(0xFF1E1E1E),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.all(Radius.circular(8)),
                                  side: BorderSide(color: Colors.redAccent, width: 1),
                                ),
                                duration: Duration(seconds: 3),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(6)),
                            child: const Row(
                              children: [
                                Icon(Icons.copy, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text('Copy', style: TextStyle(color: Colors.white, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            logger.clear();
                            setState(() {});
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(6)),
                            child: const Row(
                              children: [
                                Icon(Icons.delete, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Text('Clear', style: TextStyle(color: Colors.white, fontSize: 11)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Isi Log
                  Expanded(
                    child: ValueListenableBuilder<int>(
                      valueListenable: logger.notifier,
                      builder: (context, _, __) {
                        final logs = logger.getLogs();
                        if (logs.isEmpty) {
                          return const Center(
                            child: Text('Belum ada log.\nCoba buka halaman.', style: TextStyle(color: Colors.white54, fontSize: 12), textAlign: TextAlign.center),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: logs.length,
                          itemBuilder: (context, i) {
                            final log = logs[i];
                            Color color = Colors.white70;
                            if (log.contains('❌')) color = Colors.redAccent;
                            else if (log.contains('✅')) color = Colors.greenAccent;
                            else if (log.contains('⬆️')) color = Colors.cyanAccent;
                            else if (log.contains('⬇️')) color = Colors.amberAccent;
                            else if (log.contains('⚠️')) color = Colors.orangeAccent;

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: SelectableText(
                                log,
                                style: TextStyle(color: color, fontSize: 10, fontFamily: 'monospace', height: 1.4),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
