import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

class DrawerScreen extends StatefulWidget {
  const DrawerScreen({super.key});

  @override
  State<DrawerScreen> createState() => _DrawerScreenState();
}

class _DrawerScreenState extends State<DrawerScreen> {
  List<DrawnLine> lines = [];
  Color selectedColor = Colors.black;
  double strokeWidth = 4.0;
  bool isErasing = false;

  final GlobalKey canvasKey = GlobalKey();

  void _startLine(Offset point) {
    setState(() {
      lines.add(
        DrawnLine(
          [point],
          isErasing ? Colors.transparent : selectedColor,
          strokeWidth,
        ),
      );
    });
  }

  void _addPoint(Offset point) {
    setState(() {
      lines.last.path.add(point);
    });
  }

  Future<void> _saveDrawing() async {
    RenderRepaintBoundary boundary =
        canvasKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    ui.Image image = await boundary.toImage(pixelRatio: 3.0);
    ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    if (byteData != null) {
      Uint8List pngBytes = byteData.buffer.asUint8List();
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
        '${directory.path}/drawing_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngBytes);

      if (context.mounted) {
        Navigator.pop(
          context,
          file.path,
        ); // Return to HomeScreen with image path
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Drawing Pad"),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: Icon(isErasing ? Icons.brush : Icons.remove),
            onPressed: () => setState(() => isErasing = !isErasing),
            tooltip: isErasing ? "Use Pen" : "Use Eraser",
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveDrawing,
            tooltip: "Save Drawing",
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RepaintBoundary(
              key: canvasKey,
              child: GestureDetector(
                onPanStart: (details) => _startLine(details.localPosition),
                onPanUpdate: (details) => _addPoint(details.localPosition),
                child: CustomPaint(
                  painter: DrawingPainter(lines),
                  child: Container(color: Colors.white),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Slider(
                value: strokeWidth,
                min: 1.0,
                max: 20.0,
                label: "Size",
                onChanged: (val) => setState(() => strokeWidth = val),
              ),
              IconButton(
                icon: const Icon(Icons.color_lens),
                onPressed: () => _pickColor(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _pickColor() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Pick a color"),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: selectedColor,
            onColorChanged: (color) => setState(() {
              selectedColor = color;
              isErasing = false;
              Navigator.of(context).pop();
            }),
          ),
        ),
      ),
    );
  }
}

class DrawnLine {
  List<Offset> path;
  Color color;
  double width;

  DrawnLine(this.path, this.color, this.width);
}

class DrawingPainter extends CustomPainter {
  final List<DrawnLine> lines;
  DrawingPainter(this.lines);

  @override
  void paint(Canvas canvas, Size size) {
    for (var line in lines) {
      final paint = Paint()
        ..color = line.color
        ..strokeWidth = line.width
        ..strokeCap = StrokeCap.round
        ..blendMode = line.color == Colors.transparent
            ? BlendMode.clear
            : BlendMode.srcOver;

      for (int i = 0; i < line.path.length - 1; i++) {
        canvas.drawLine(line.path[i], line.path[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
