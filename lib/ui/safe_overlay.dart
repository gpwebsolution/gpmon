/// Proteção de overlay: um erro de build dentro de um overlay não pode
/// substituir o jogo inteiro pela tela de crash.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../game/crash_log.dart';
import 'crash_screen.dart';

class SafeOverlayScope extends InheritedWidget {
  final String label;
  final void Function(Object error, StackTrace? stack)? onError;

  const SafeOverlayScope({
    super.key,
    required this.label,
    this.onError,
    required super.child,
  });

  // Busca o escopo de proteção acima na árvore de widgets.
  static SafeOverlayScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SafeOverlayScope>();

  @override
  bool updateShouldNotify(SafeOverlayScope oldWidget) =>
      oldWidget.label != label || oldWidget.onError != onError;
}

class SafeOverlay extends StatefulWidget {
  final String label;
  final Widget child;
  final void Function(Object error, StackTrace? stack)? onError;

  const SafeOverlay({
    super.key,
    required this.label,
    required this.child,
    this.onError,
  });

  // Registra o substituto global para erros de desenho.
  static void installErrorBuilder() {
    ErrorWidget.builder = errorWidgetBuilder;
  }

  static Widget errorWidgetBuilder(FlutterErrorDetails details) =>
      _SafeOverlayError(details: details);

  @override
  State<SafeOverlay> createState() => _SafeOverlayState();
}

class _SafeOverlayState extends State<SafeOverlay> {
  @override
  Widget build(BuildContext context) {
    return SafeOverlayScope(
      label: widget.label,
      onError: widget.onError,
      child: widget.child,
    );
  }
}

class _SafeOverlayError extends StatefulWidget {
  final FlutterErrorDetails details;
  const _SafeOverlayError({required this.details});

  @override
  State<_SafeOverlayError> createState() => _SafeOverlayErrorState();
}

class _SafeOverlayErrorState extends State<_SafeOverlayError> {
  bool _reported = false;

  @override
  Widget build(BuildContext context) {
    // Exibe tela de erro ou registra a falha do overlay.
    final scope = SafeOverlayScope.maybeOf(context);
    if (scope == null) {
      return CrashScreen(
        message: 'Algo deu errado ao desenhar a tela.\n'
            '${widget.details.exceptionAsString()}',
      );
    }
    // Registra o erro apenas uma vez por overlay.
    if (!_reported) {
      _reported = true;
      final error = widget.details.exception;
      final stack = widget.details.stack;
      unawaited(CrashLog.note(
        'Overlay ${scope.label} falhou ao desenhar: '
        '${widget.details.exceptionAsString()}',
        stack: stack,
      ));
      if (scope.onError != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          scope.onError?.call(error, stack);
        });
      }
    }
    return const SizedBox.shrink();
  }
}
