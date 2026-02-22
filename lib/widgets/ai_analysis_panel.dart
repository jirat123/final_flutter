import 'package:flutter/material.dart';

class AiAnalysisPanel extends StatelessWidget {
  final String label;
  final double confidence;
  final String? mappedType;
  final bool isProcessing;

  const AiAnalysisPanel({
    super.key,
    required this.label,
    required this.confidence,
    this.mappedType,
    this.isProcessing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.blue[50],
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(isProcessing ? Icons.hourglass_top : Icons.psychology,
                color: Colors.indigo, size: 22),
              const SizedBox(width: 8),
              const Text('AI Analysis',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15,
                  color: Colors.indigo)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isProcessing
                    ? Colors.orange.withValues(alpha: 0.2)
                    : Colors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8)),
                child: Text(isProcessing ? 'Processing' : 'Complete',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                    color: isProcessing ? Colors.orange : Colors.green)),
              ),
            ]),
            const Divider(),
            _infoRow('Detected Label', label),
            _infoRow('Confidence', '${(confidence * 100).toStringAsFixed(2)}%'),
            if (mappedType != null)
              _infoRow('Auto-mapped Type', mappedType!),
            _infoRow('Model Version', 'Custom Election v1.0'),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        SizedBox(width: 130,
          child: Text(key, style: const TextStyle(fontSize: 12, color: Colors.grey))),
        Expanded(child: Text(value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      ]),
    );
  }
}
