import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'cooking_ai_service.dart';

class CookingFoodRecognitionScreen extends StatefulWidget {
  const CookingFoodRecognitionScreen({super.key});

  @override
  State<CookingFoodRecognitionScreen> createState() =>
      _CookingFoodRecognitionScreenState();
}

class _CookingFoodRecognitionScreenState
    extends State<CookingFoodRecognitionScreen> {
  static const Color primaryColor = Color(0xFF5147A8);
  static const Color darkColor = Color(0xFF25245A);

  final CookingAIService _aiService = CookingAIService();

  final List<String> _categories = [
    'Vegetables',
    'Eggs',
    'Utensils',
  ];

  String _selectedCategory = 'Vegetables';

  Uint8List? _selectedImage;
  CookingPrediction? _prediction;

  CameraController? _cameraController;

  bool _isCameraOpen = false;
  bool _isLoading = false;
  bool _isProcessing = false;

  String? _errorMessage;

  Future<void> _pickImage() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.image,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Could not read the selected image.');
      }

      await _stopCamera();

      if (!mounted) return;

      setState(() {
        _selectedImage = bytes;
        _prediction = null;
        _errorMessage = null;
      });
    } catch (e) {
      _showError('Image selection failed: $e');
    }
  }

  Future<void> _openCamera() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera found on this device.');
      }

      final selectedCamera = cameras.firstWhere(
        (camera) =>
            camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        selectedCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isCameraOpen = true;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Camera could not be opened: $e';
      });
    }
  }

  Future<void> _capturePhoto() async {
    final controller = _cameraController;

    if (controller == null ||
        !controller.value.isInitialized ||
        controller.value.isTakingPicture) {
      return;
    }

    try {
      final photo = await controller.takePicture();
      final bytes = await photo.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedImage = bytes;
        _prediction = null;
        _errorMessage = null;
        _isCameraOpen = false;
      });

      await _stopCamera();
    } catch (e) {
      _showError('Could not capture photo: $e');
    }
  }

  Future<void> _stopCamera() async {
    final controller = _cameraController;

    _cameraController = null;

    if (mounted) {
      setState(() {
        _isCameraOpen = false;
      });
    }

    if (controller != null) {
      await controller.dispose();
    }
  }

  Future<void> _recognizeImage() async {
    if (_selectedImage == null || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _prediction = null;
      _errorMessage = null;
    });

    try {
      final result = await _aiService.predict(
        category: _selectedCategory,
        imageBytes: _selectedImage!,
      );

      if (!mounted) return;

      setState(() {
        _prediction = result;
        _isProcessing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _errorMessage = 'Recognition failed: $e';
      });
    }
  }

  void _changeCategory(String category) {
    setState(() {
      _selectedCategory = category;
      _prediction = null;
      _errorMessage = null;
    });
  }

  void _clearImage() {
    setState(() {
      _selectedImage = null;
      _prediction = null;
      _errorMessage = null;
    });
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  String _formatLabel(String label) {
    return label.replaceAll('_', ' ');
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _aiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FC),
      appBar: AppBar(
        title: const Text(
          'AI Food Recognition',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: darkColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildIntroduction(),
              const SizedBox(height: 24),
              _buildCategorySelector(),
              const SizedBox(height: 22),
              _buildImageSection(),
              const SizedBox(height: 20),
              _buildActionButtons(),
              if (_isProcessing) ...[
                const SizedBox(height: 24),
                _buildLoading(),
              ],
              if (_prediction != null) ...[
                const SizedBox(height: 24),
                _buildResult(),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 18),
                _buildError(),
              ],
              const SizedBox(height: 20),
              _buildInformation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIntroduction() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF25245A),
            Color(0xFF5147A8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.document_scanner_rounded,
            color: Colors.white,
            size: 34,
          ),
          SizedBox(height: 12),
          Text(
            'Smart Kitchen Recognition',
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Use AI to identify vegetables, check eggs and recognize kitchen utensils.',
            style: TextStyle(
              color: Colors.white70,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Recognition Category',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF25245A),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: _categories.map((category) {
            final selected = category == _selectedCategory;

            IconData icon;

            switch (category) {
              case 'Vegetables':
                icon = Icons.eco_rounded;
                break;
              case 'Eggs':
                icon = Icons.egg_alt_rounded;
                break;
              default:
                icon = Icons.restaurant_rounded;
            }

            return ChoiceChip(
              avatar: Icon(
                icon,
                size: 17,
                color: selected ? Colors.white : primaryColor,
              ),
              label: Text(category),
              selected: selected,
              selectedColor: primaryColor,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: selected ? Colors.white : darkColor,
                fontWeight: FontWeight.w600,
              ),
              onSelected: _isProcessing
                  ? null
                  : (_) => _changeCategory(category),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select or Capture Image',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF25245A),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          height: 270,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.2),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: primaryColor,
                  ),
                )
              : _isCameraOpen && _cameraController != null
                  ? CameraPreview(_cameraController!)
                  : _selectedImage != null
                      ? Image.memory(
                          _selectedImage!,
                          fit: BoxFit.contain,
                        )
                      : _buildEmptyImage(),
        ),
      ],
    );
  }

  Widget _buildEmptyImage() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_a_photo_rounded,
          size: 55,
          color: primaryColor.withValues(alpha: 0.55),
        ),
        const SizedBox(height: 12),
        const Text(
          'No image selected',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: darkColor,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Capture a photo or choose from gallery',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    if (_isCameraOpen) {
      return Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _capturePhoto,
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text('Capture Photo'),
              style: _primaryButtonStyle(),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filledTonal(
            onPressed: _stopCamera,
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Close camera',
          ),
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isLoading || _isProcessing
                    ? null
                    : _openCamera,
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Camera'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: const BorderSide(color: primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isLoading || _isProcessing
                    ? null
                    : _pickImage,
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Gallery'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  side: const BorderSide(color: primaryColor),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _selectedImage == null ||
                    _isProcessing ||
                    _isLoading
                ? null
                : _recognizeImage,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Recognize with AI'),
            style: _primaryButtonStyle(),
          ),
        ),
        if (_selectedImage != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isProcessing ? null : _clearImage,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Remove Image'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
          ),
        ],
      ],
    );
  }

  ButtonStyle _primaryButtonStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      disabledBackgroundColor: Colors.grey.shade300,
      disabledForegroundColor: Colors.grey.shade600,
      padding: const EdgeInsets.symmetric(vertical: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  Widget _buildLoading() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(color: primaryColor),
          SizedBox(height: 12),
          Text(
            'AI is analyzing your image...',
            style: TextStyle(
              color: darkColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final result = _prediction!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.green.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
              ),
              SizedBox(width: 9),
              Text(
                'Recognition Result',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _formatLabel(result.label),
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Prediction confidence',
                style: TextStyle(color: Colors.black54),
              ),
              Text(
                '${result.confidence.toStringAsFixed(2)}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (result.confidence / 100).clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Model: $_selectedCategory',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(
          color: Colors.red.shade800,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildInformation() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFECEAF8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: primaryColor,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Choose the correct category before recognition. Results are AI predictions and may not always be accurate.',
              style: TextStyle(
                color: darkColor,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
