import 'dart:typed_data';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

class CameraOverlayScreen extends StatefulWidget {
  final String imagePath;

  const CameraOverlayScreen({super.key, required this.imagePath});

  @override
  State<CameraOverlayScreen> createState() => _CameraOverlayScreenState();
}

class _CameraOverlayScreenState extends State<CameraOverlayScreen> {
  CameraController? _controller;
  late List<CameraDescription> _cameras;
  int _selectedCameraIndex = 0;
  double _opacity = 0.3;
  double _scale = 1.0;
  double _baseScale = 1.0;
  Uint8List? _processedImageBytes;

  bool _showPositionControls = false;
  Offset _imageOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    _controller = CameraController(
      _cameras[_selectedCameraIndex],
      ResolutionPreset.high,
    );
    await _controller!.initialize();
    setState(() {});
  }

  void _switchCamera() async {
    if (_cameras.length < 2) return;

    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    _controller = CameraController(
      _cameras[_selectedCameraIndex],
      ResolutionPreset.high,
    );
    await _controller!.initialize();
    setState(() {});
  }

  Future<void> _removeWhiteBackground() async {
    final byteData = await rootBundle.load(widget.imagePath);
    final Uint8List bytes = byteData.buffer.asUint8List();

    final img.Image? image = img.decodeImage(bytes);
    if (image == null) return;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        if (pixel.r > 240 && pixel.g > 240 && pixel.b > 240) {
          image.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }

    final Uint8List pngBytes = Uint8List.fromList(img.encodePng(image));
    setState(() {
      _processedImageBytes = pngBytes;
    });
  }

  void _moveImage(Offset offset) {
    setState(() {
      _imageOffset += offset;
    });
  }

  void _resetImagePosition() {
    setState(() {
      _imageOffset = Offset.zero;
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple[600],
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Return to Home",
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.cameraswitch, color: Colors.white),
            tooltip: "Switch Camera",
            onPressed: _switchCamera,
          ),
          IconButton(
            icon: const Icon(Icons.auto_fix_normal, color: Colors.white),
            tooltip: "Remove white background",
            onPressed: _removeWhiteBackground,
          ),
          IconButton(
            icon: Icon(
              _showPositionControls ? Icons.close : Icons.open_with,
              color: Colors.white,
            ),
            tooltip: "Adjust Image Position",
            onPressed: () {
              setState(() {
                _showPositionControls = !_showPositionControls;
              });
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Camera Preview
          Positioned.fill(child: CameraPreview(_controller!)),

          // 2. Overlay Image
          Positioned.fill(
            child: Center(
              child: Transform.translate(
                offset: _imageOffset,
                child: Transform.scale(
                  scale: _scale,
                  child: _processedImageBytes != null
                      ? Opacity(
                          opacity: _opacity,
                          child: Image.memory(
                            _processedImageBytes!,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                        )
                      : Opacity(
                          opacity: _opacity,
                          child: widget.imagePath.startsWith('assets/')
                              ? Image.asset(
                                  widget.imagePath,
                                  fit: BoxFit.contain,
                                )
                              : Image.file(
                                  File(widget.imagePath),
                                  fit: BoxFit.contain,
                                ),
                        ),
                ),
              ),
            ),
          ),

          // 3. Optional Position Controls (top-right below AppBar)
          if (_showPositionControls)
            Positioned(
              top: 10,
              right: 10,
              child: Column(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_upward,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          offset: Offset(0.5, -2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    onPressed: () => _moveImage(const Offset(0, -10)),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              offset: Offset(0.5, -2),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                        onPressed: () => _moveImage(const Offset(-10, 0)),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: Colors.black54,
                              offset: Offset(0.5, -2),
                              blurRadius: 2,
                            ),
                          ],
                        ),
                        onPressed: () => _moveImage(const Offset(10, 0)),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.arrow_downward,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          offset: Offset(0.5, -2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    onPressed: () => _moveImage(const Offset(0, 10)),
                  ),
                ],
              ),
            ),

          // 4. Sliders at Bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.white.withOpacity(0.9),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 50),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text("Opacity"),
                      SizedBox(
                        width: 250,
                        child: Slider(
                          value: _opacity,
                          onChanged: (value) {
                            setState(() => _opacity = value);
                          },
                          min: 0.0,
                          max: 1.0,
                          divisions: 10,
                          label: _opacity.toStringAsFixed(1),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text("Size"),
                      SizedBox(
                        width: 270,
                        child: Slider(
                          value: _scale,
                          onChanged: (value) {
                            setState(() => _scale = value);
                          },
                          min: 0.5,
                          max: 3.0,
                          divisions: 20,
                          label: _scale.toStringAsFixed(2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
