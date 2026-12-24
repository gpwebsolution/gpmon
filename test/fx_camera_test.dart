import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/fx/fx_layer.dart';

void main() {
  group('FxLayerController câmera', () {
    test('zoom aproxima no meio e volta ao normal no fim', () {
      final fx = FxLayerController();
      expect(fx.cameraScale, 1.0);

      fx.zoom(amount: 0.08, frames: 10);
      fx.setFrame(5);
      expect(fx.cameraScale, closeTo(1.08, 1e-9));

      fx.setFrame(10);
      expect(fx.cameraScale, 1.0);
      fx.dispose();
    });

    test('pan desloca com ease-out e expira', () {
      final fx = FxLayerController();
      fx.pan(dx: 4, dy: -2, frames: 10);

      fx.setFrame(0);
      expect(fx.cameraOffset, Offset.zero);

      fx.setFrame(5);
      expect(fx.cameraOffset, const Offset(3, -2));

      fx.setFrame(10);
      expect(fx.cameraOffset, Offset.zero);
      fx.dispose();
    });

    test('zooms simultâneos se multiplicam', () {
      final fx = FxLayerController();
      fx.zoom(amount: 0.1, frames: 10);
      fx.zoom(amount: 0.1, frames: 10);
      fx.setFrame(5);
      expect(fx.cameraScale, closeTo(1.21, 1e-9));
      fx.dispose();
    });

    test('câmera não interfere no tremor de tela', () {
      final fx = FxLayerController();
      fx.shake(ampX: 2, frames: 4);
      fx.pan(dx: 6, dy: 0, frames: 10);
      fx.setFrame(2);

      expect(fx.shakeOffset.dx.abs(), greaterThan(0));
      expect(fx.cameraOffset.dx, greaterThan(0));
      fx.dispose();
    });
  });
}
