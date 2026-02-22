import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import '../providers/app_state.dart';

class TfliteHelper {
  static final TfliteHelper _inst = TfliteHelper._();
  TfliteHelper._();
  factory TfliteHelper() => _inst;

  Interpreter? _interp;
  List<String> _labels = [];
  bool _ready = false;
  String _loadError = '';
  final _state = AppState();

  bool get isLoaded => _ready;
  String get loadError => _loadError;

  Future<void> loadModel() async {
    try {
      final modelData = await rootBundle.load('assets/model_unquant.tflite');
      _interp = Interpreter.fromBuffer(modelData.buffer.asUint8List());
      var raw = await rootBundle.loadString('assets/labels.txt');
      _labels = raw.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
      _ready = true;
      _loadError = '';
      _state.setAiLoaded(true);
      _state.addActivity('AI Model loaded: ${_labels.length} classes');
    } catch (e) {
      _ready = false;
      _loadError = e.toString();
      _state.setAiLoaded(false);
      _state.addActivity('AI Model load FAILED: $e');
    }
  }

  Future<Map<String, dynamic>?> classifyImage(String path) async {
    if (!_ready || _interp == null) return null;
    _state.setAiProcessing(true);
    try {
      var rawBytes = await File(path).readAsBytes();
      var decoded = img.decodeImage(rawBytes);
      if (decoded == null) {
        _state.setAiProcessing(false);
        return null;
      }

      var inTensor = _interp!.getInputTensor(0);
      var inShape = inTensor.shape;
      int h = inShape[1], w = inShape[2];
      var resized = img.copyResize(decoded, width: w, height: h);

      final isFloat = inTensor.type.toString().contains('float');

      if (isFloat) {
        var inp = List.generate(1, (_) => List.generate(h, (y) =>
          List.generate(w, (x) {
            var px = resized.getPixel(x, y);
            return [px.r / 255.0, px.g / 255.0, px.b / 255.0];
          })
        ));
        var outShape = _interp!.getOutputTensor(0).shape;
        var out = List.generate(1, (_) => List<double>.filled(outShape[1], 0.0));
        _interp!.run(inp, out);
        return _pickBest(out[0]);
      } else {
        var inp = List.generate(1, (_) => List.generate(h, (y) =>
          List.generate(w, (x) {
            var px = resized.getPixel(x, y);
            return [px.r.toInt(), px.g.toInt(), px.b.toInt()];
          })
        ));
        var outShape = _interp!.getOutputTensor(0).shape;
        var out = List.generate(1, (_) => List<int>.filled(outShape[1], 0));
        _interp!.run(inp, out);
        var probs = out[0].map((v) => v / 255.0).toList();
        return _pickBest(probs);
      }
    } catch (e) {
      _state.setAiProcessing(false);
      _state.addActivity('AI classify error: $e');
      return {'error': e.toString()};
    }
  }

  Map<String, dynamic> _pickBest(List<double> probs) {
    int best = 0;
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) best = i;
    }
    var lbl = best < _labels.length ? _labels[best] : 'unknown';
    _state.setAiProcessing(false);
    _state.addActivity('AI Classified: $lbl (${(probs[best] * 100).toStringAsFixed(1)}%)');
    return {'label': lbl, 'confidence': probs[best]};
  }

  void dispose() { _interp?.close(); }
}
