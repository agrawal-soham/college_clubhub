import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';

import '../services/firestore_service.dart';

class CsvImportMapperScreen extends StatefulWidget {
  const CsvImportMapperScreen({super.key, required this.interviewId});
  final String interviewId;

  @override
  State<CsvImportMapperScreen> createState() => _CsvImportMapperScreenState();
}

class _CsvImportMapperScreenState extends State<CsvImportMapperScreen> {
  final FirestoreService _firestoreService = FirestoreService();

  List<List<dynamic>>? _csvData;
  List<String> _headers = [];
  bool _isLoading = false;
  String? _errorText;

  String? _selectedNameCol;
  String? _selectedEmailCol;
  String? _selectedRollCol;

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        final csvString = utf8.decode(result.files.single.bytes!);
        final parsed = const CsvToListConverter().convert(csvString);

        if (parsed.isEmpty) {
          setState(() => _errorText = 'CSV file is empty');
          return;
        }

        setState(() {
          _csvData = parsed;
          _headers = parsed.first.map((e) => e.toString().trim()).toList();
          _errorText = null;

          // Auto-guess columns
          _selectedNameCol = _headers.cast<String?>().firstWhere(
              (h) => h?.toLowerCase().contains('name') ?? false,
              orElse: () => null);
          _selectedEmailCol = _headers.cast<String?>().firstWhere(
              (h) => h?.toLowerCase().contains('email') ?? false,
              orElse: () => null);
          _selectedRollCol = _headers.cast<String?>().firstWhere(
              (h) => h?.toLowerCase().contains('roll') ?? false,
              orElse: () => null);
        });
      }
    } catch (e) {
      setState(() => _errorText = 'Error reading file: $e');
    }
  }

  Future<void> _importData() async {
    if (_selectedNameCol == null || _selectedEmailCol == null || _selectedRollCol == null) {
      setState(() => _errorText = 'Please map all required columns.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      final nameIdx = _headers.indexOf(_selectedNameCol!);
      final emailIdx = _headers.indexOf(_selectedEmailCol!);
      final rollIdx = _headers.indexOf(_selectedRollCol!);

      List<Map<String, dynamic>> candidates = [];

      for (int i = 1; i < _csvData!.length; i++) {
        final row = _csvData![i];
        if (row.isEmpty || row.length <= emailIdx || row[emailIdx].toString().trim().isEmpty) {
          continue;
        }

        final email = row[emailIdx].toString().trim();
        final name = row.length > nameIdx ? row[nameIdx].toString().trim() : 'Unknown';
        final rollNumber = row.length > rollIdx ? row[rollIdx].toString().trim() : '';

        Map<String, dynamic> formData = {};
        for (int j = 0; j < _headers.length; j++) {
          if (j != nameIdx && j != emailIdx && j != rollIdx && j < row.length) {
            formData[_headers[j]] = row[j].toString().trim();
          }
        }

        candidates.add({
          'name': name,
          'email': email,
          'rollNumber': rollNumber,
          'formData': formData,
        });
      }

      await _firestoreService.importCandidatesFromCsv(
        interviewId: widget.interviewId,
        parsedCandidates: candidates,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully imported ${candidates.length} candidates!'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _errorText = 'Import failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        foregroundColor: Colors.white,
        title: const Text('Import CSV'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_csvData == null) ...[
                const Text(
                  'Upload Google Form Responses',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  'Download your responses as a .csv file and upload them here. We will map the data and add candidates to the interview queue.',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('SELECT CSV FILE'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD4A017),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ] else ...[
                const Text(
                  'Map Columns',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Found ${_csvData!.length - 1} rows. Please map the required fields.',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                ),
                const SizedBox(height: 20),
                _buildDropdown('Name Column', _selectedNameCol, (v) => setState(() => _selectedNameCol = v)),
                const SizedBox(height: 16),
                _buildDropdown('Email Column', _selectedEmailCol, (v) => setState(() => _selectedEmailCol = v)),
                const SizedBox(height: 16),
                _buildDropdown('Roll Number Column', _selectedRollCol, (v) => setState(() => _selectedRollCol = v)),
                const SizedBox(height: 24),
                Text(
                  'All other columns will be saved as interview answers.',
                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12, fontStyle: FontStyle.italic),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _importData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('IMPORT CANDIDATES', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _csvData = null;
                      _headers = [];
                    }),
                    child: const Text('Choose a different file', style: TextStyle(color: Color(0xFFD4A017))),
                  ),
                ),
              ],
              if (_errorText != null) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B1A1A).withOpacity(0.1),
                    border: Border.all(color: const Color(0xFF8B1A1A)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFEF5350)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_errorText!, style: const TextStyle(color: Color(0xFFEF5350))),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, String? value, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white.withOpacity(0.6)),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              dropdownColor: const Color(0xFF2A2A2A),
              hint: Text('Select column', style: TextStyle(color: Colors.white.withOpacity(0.3))),
              style: const TextStyle(color: Colors.white),
              items: _headers.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
