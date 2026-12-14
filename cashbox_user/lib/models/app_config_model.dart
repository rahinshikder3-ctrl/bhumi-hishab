import 'package:cloud_firestore/cloud_firestore.dart';

class AppConfigModel {
  final bool maintenanceMode;
  final bool enableStock;
  final bool enablePdfReport;
  final bool enableTagada;
  final bool enableSubscriptions;
  final bool enableMultiBusiness;
  final bool enableBusinessNotes;
  final bool enableGroupTagada;
  final bool enableQrCode;
  final bool enableBannerAds;
  final String bannerPosition; // 'top' | 'bottom'
  final String bkashNumber;
  final String nagadNumber;
  final String supportPhone;
  final double monthlyPrice;
  final double yearlyPrice;
  final String bannerTextBn;
  final String bannerTextEn;

  const AppConfigModel({
    this.maintenanceMode = false,
    this.enableStock = true,
    this.enablePdfReport = true,
    this.enableTagada = true,
    this.enableSubscriptions = true,
    this.enableMultiBusiness = true,
    this.enableBusinessNotes = true,
    this.enableGroupTagada = true,
    this.enableQrCode = true,
    this.enableBannerAds = true,
    this.bannerPosition = 'top',
    this.bkashNumber = '',
    this.nagadNumber = '',
    this.supportPhone = '01700-000000',
    this.monthlyPrice = 99,
    this.yearlyPrice = 999,
    this.bannerTextBn = '',
    this.bannerTextEn = '',
  });

  factory AppConfigModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return AppConfigModel(
      maintenanceMode: data['maintenanceMode'] ?? false,
      enableStock: data['enableStock'] ?? true,
      enablePdfReport: data['enablePdfReport'] ?? true,
      enableTagada: data['enableTagada'] ?? true,
      enableSubscriptions: data['enableSubscriptions'] ?? true,
      enableMultiBusiness: data['enableMultiBusiness'] ?? true,
      enableBusinessNotes: data['enableBusinessNotes'] ?? true,
      enableGroupTagada: data['enableGroupTagada'] ?? true,
      enableQrCode: data['enableQrCode'] ?? true,
      enableBannerAds: data['enableBannerAds'] ?? true,
      bannerPosition: (data['bannerPosition'] ?? 'top').toString(),
      bkashNumber: data['bkashNumber'] ?? '',
      nagadNumber: data['nagadNumber'] ?? '',
      supportPhone: data['supportPhone'] ?? '01700-000000',
      monthlyPrice: (data['monthlyPrice'] as num?)?.toDouble() ?? 99,
      yearlyPrice: (data['yearlyPrice'] as num?)?.toDouble() ?? 999,
      bannerTextBn: data['bannerTextBn'] ?? '',
      bannerTextEn: data['bannerTextEn'] ?? '',
    );
  }
}
