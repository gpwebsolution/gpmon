import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/crash_log.dart';

/// Tela amigável de falha com botão para copiar o log.
class CrashScreen extends StatefulWidget {
  /// Permite injetar o leitor de log nos testes (sem I/O real no FakeAsync).
  static Future<String?> Function()? logReader;

  final String message;
  const CrashScreen({super.key, this.message = 'Algo deu errado.'});

  @override
  State<CrashScreen> createState() => _CrashScreenState();
}

class _CrashScreenState extends State<CrashScreen> {
  bool _copied = false;

  // Copia o log de erro para a área de transferência.
  Future<void> _copy() async {
    final log = await (CrashScreen.logReader ?? CrashLog.read)();
    await Clipboard.setData(ClipboardData(text: log ?? widget.message));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071120),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'GPMON',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 20),
                // Botão que copia o log e muda o texto.
                ElevatedButton(
                  key: const Key('crash-copy'),
                  onPressed: _copy,
                  child: Text(_copied ? 'LOG COPIADO' : 'COPIAR LOG'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// App mínimo para falhas de inicialização (antes do jogo carregar).
class CrashApp extends StatelessWidget {
  final String message;
  const CrashApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    // Monta um app mínimo para mostrar o erro.
    return MaterialApp(
      title: 'GPMON',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'PixelifySans',
      ),
      home: CrashScreen(message: message),
    );
  }
}
