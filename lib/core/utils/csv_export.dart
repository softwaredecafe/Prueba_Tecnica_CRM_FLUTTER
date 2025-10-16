import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/database_service_unified.dart';
import '../../data/models/opportunity.dart';

class CsvExportService {
  static Future<String> generateOpportunitiesCsv({
    OpportunityStage? stage,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final csvContent = await DatabaseService().exportOpportunitiesToCsv(
        stage: stage,
        startDate: startDate,
        endDate: endDate,
      );
      return csvContent;
    } catch (e) {
      throw Exception('Error generando CSV: $e');
    }
  }

  static Future<void> saveAndShareCsv(String csvContent, String fileName) async {
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName.csv');
        await file.writeAsString(csvContent, flush: true);

        await Share.shareXFiles(
          [XFile(file.path)],
          text: 'Exportación de oportunidades - Mini CRM',
        );

        print('✅ CSV guardado y compartido en dispositivo móvil: ${file.path}');
      } else {
        print('📁 CSV LISTO PARA DESCARGAR (ejecuta en Android para descarga real):');
        print('=' * 60);
        print(csvContent);
        print('=' * 60);
        print('💾 En Android/iOS se descargaría el archivo: $fileName.csv');
        
        await Share.share(
          csvContent,
          subject: 'Exportación de oportunidades - Mini CRM',
        );
      }
    } catch (e) {
      print('❌ Error con CSV: $e');
      
      await Share.share(
        csvContent,
        subject: 'Exportación de oportunidades - Mini CRM',
      );
      print('✅ CSV compartido como texto (fallback universal)');
    }
  }
}