import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:docx_to_text/docx_to_text.dart';

class TextExtractor {
  /// Extracts text from a PDF file
  Future<String> extractFromPdf(File file) async {
    try {
      // Load the PDF document
      final PdfDocument document = PdfDocument(inputBytes: await file.readAsBytes());
      
      // Extract text from all pages
      String extractedText = PdfTextExtractor(document).extractText();
      
      // Dispose the document
      document.dispose();
      
      if (extractedText.trim().isEmpty) {
        throw Exception('No text could be extracted from the PDF file');
      }
      
      return extractedText;
    } catch (e) {
      throw Exception('Failed to extract text from PDF: $e');
    }
  }

  /// Extracts text from a DOCX file
  Future<String> extractFromDocx(File file) async {
    try {
      // Read the file as bytes
      final bytes = await file.readAsBytes();
      
      // Extract text using docx_to_text package
      final text = docxToText(bytes);
      
      if (text.trim().isEmpty) {
        throw Exception('No text could be extracted from the DOCX file');
      }
      
      return text;
    } catch (e) {
      throw Exception('Failed to extract text from DOCX: $e');
    }
  }

  /// Extracts text from either PDF or DOCX file based on extension
  Future<String> extractText(File file) async {
    final extension = file.path.toLowerCase().split('.').last;
    
    switch (extension) {
      case 'pdf':
        return await extractFromPdf(file);
      case 'docx':
        return await extractFromDocx(file);
      default:
        throw Exception('Unsupported file format: $extension. Only PDF and DOCX are supported.');
    }
  }
}
