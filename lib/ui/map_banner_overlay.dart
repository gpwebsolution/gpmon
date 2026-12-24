/// Faixa temporária com o nome da área, como no overworld do Red.
library;

import 'package:flutter/material.dart';
import '../game/controller.dart';
import 'gb.dart';

class MapBannerOverlay extends StatefulWidget {
  static const duration = Duration(seconds: 2);

  final GameController ctrl;
  const MapBannerOverlay({super.key, required this.ctrl});

  @override
  State<MapBannerOverlay> createState() => _MapBannerOverlayState();
}

class _MapBannerOverlayState extends State<MapBannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  String? _name;
  int _token = -1;
  bool _belowSafari = false;

  // Inicia a animação e escuta mudanças do jogo.
  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: MapBannerOverlay.duration,
    );
    _token = widget.ctrl.mapBannerToken;
    _readBanner(initial: true);
    widget.ctrl.addListener(_onCtrl);
  }

  @override
  void didUpdateWidget(covariant MapBannerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ctrl != widget.ctrl) {
      oldWidget.ctrl.removeListener(_onCtrl);
      _token = widget.ctrl.mapBannerToken;
      _readBanner();
      widget.ctrl.addListener(_onCtrl);
    }
  }

  @override
  void dispose() {
    widget.ctrl.removeListener(_onCtrl);
    _anim.dispose();
    super.dispose();
  }

  void _onCtrl() {
    if (widget.ctrl.mapBannerToken == _token) return;
    _readBanner();
  }

  // Atualiza nome e animação conforme o estado atual.
  void _readBanner({bool initial = false}) {
    _token = widget.ctrl.mapBannerToken;
    _name = widget.ctrl.mapBannerName;
    _belowSafari = widget.ctrl.safariHudVisible;
    final name = _name;
    if (name != null && name.isNotEmpty) {
      _anim.forward(from: 0);
    } else {
      _anim.stop();
    }
    if (!initial && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final name = _name;
        // Esconde o banner quando há um modal aberto.
        final hiddenByModal = widget.ctrl.inGame && widget.ctrl.modal;
        if (name == null || name.isEmpty || _anim.value >= 1 || hiddenByModal) {
          return const SizedBox.shrink();
        }
        // Permite que toques passem pelo banner.
        return IgnorePointer(
          child: GbScaled(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 4, top: _belowSafari ? 36 : 4),
                child: KeyedSubtree(
                  key: const Key('mapBanner'),
                  child: GbBox(
                    padding: const EdgeInsets.fromLTRB(3, 3, 3, 3),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 142),
                      child: AutoFitText(
                        name,
                        style: Gb.text(size: 8),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
