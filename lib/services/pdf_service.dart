import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/note.dart';

class PdfService {
  /// Exporte une note en PDF
  static Future<void> exportNote({
    required Note note,
    required String authorName,
  }) async {
    final pdf = pw.Document(
      title: note.title,
      author: authorName,
      creator: 'Smart Study AI',
    );

    // Couleur de la catégorie
final categoryColor = _getCategoryColor(
  note.tags.isNotEmpty ? note.tags.first : null,
);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(0),
        header: (context) => _buildHeader(note, categoryColor),
        footer: (context) => _buildFooter(context, authorName),
        build: (context) => [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // 📅 Date
                pw.Row(
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey200,
                        borderRadius: pw.BorderRadius.circular(20),
                      ),
                      child: pw.Text(
                        DateFormat('dd MMMM yyyy à HH:mm').format(note.createdAt),
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),

                // 📝 Titre
                pw.Text(
                  note.title,
                  style: pw.TextStyle(
                    fontSize: 28,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 20),

                // ─── Séparateur
                pw.Container(
                  width: 60,
                  height: 4,
                  color: categoryColor,
                ),
                pw.SizedBox(height: 24),

                // 📄 Contenu
                pw.Text(
                  note.content.isEmpty ? '(Note vide)' : note.content,
                  style: pw.TextStyle(
                    fontSize: 13,
                    lineSpacing: 6,
                    color: PdfColors.grey800,
                  ),
                  textAlign: pw.TextAlign.justify,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // Affiche le dialog de téléchargement / impression
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: '${_sanitizeFilename(note.title)}.pdf',
    );
  }

  // ============== HEADER ==============
  static pw.Widget _buildHeader(Note note, PdfColor categoryColor) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [PdfColors.indigo700, PdfColors.purple700],
          begin: pw.Alignment.topLeft,
          end: pw.Alignment.bottomRight,
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Row(
            children: [
              pw.Container(
                width: 32,
                height: 32,
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Center(
                  child: pw.Text(
                    'S',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo700,
                    ),
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Smart Study AI',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Ton assistant intelligent',
                    style: const pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
if (note.tags.isNotEmpty)
  pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: pw.BoxDecoration(
      color: PdfColors.white,
      borderRadius: pw.BorderRadius.circular(20),
    ),
    child: pw.Text(
      note.tags.first,
      style: pw.TextStyle(
        color: categoryColor,
        fontSize: 11,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  ),
        ],
      ),
    );
  }

  // ============== FOOTER ==============
  static pw.Widget _buildFooter(pw.Context context, String authorName) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 40, vertical: 16),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Auteur : $authorName',
            style: const pw.TextStyle(
              color: PdfColors.grey600,
              fontSize: 9,
            ),
          ),
          pw.Text(
            'Page ${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(
              color: PdfColors.grey600,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  // ============== UTILS ==============
  static PdfColor _getCategoryColor(String? category) {
    switch (category) {
      case 'Maths':
        return PdfColors.blue700;
      case 'Physique':
        return PdfColors.purple700;
      case 'Chimie':
        return PdfColors.green700;
      case 'Histoire':
        return PdfColors.brown700;
      case 'Langues':
        return PdfColors.orange700;
      case 'Informatique':
        return PdfColors.indigo700;
      case 'Biologie':
        return PdfColors.teal700;
      default:
        return PdfColors.grey700;
    }
  }

  static String _sanitizeFilename(String name) {
    return name
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(' ', '_')
        .trim();
  }
}